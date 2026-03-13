import { Context, Hono } from "hono";
import { SignJWT, createRemoteJWKSet, jwtVerify, errors as joseErrors } from "jose";
import { and, eq, gte, isNull } from "drizzle-orm";
import { createDb } from "../db";
import { refreshTokens, revokedAccessTokens, users } from "../db/schema";
import { authMiddleware } from "../middleware/auth";
import {
  generateResetToken,
  generateSessionToken,
  hashPassword,
  isValidEmail,
  normalizeEmail,
  sha256Hex,
  verifyPassword,
} from "../lib/auth";
import { sendPasswordResetEmail } from "../lib/email";
import { resolveEffectiveEntitlements } from "../lib/entitlements";

const MIN_PASSWORD_LENGTH = 8;
const RESET_TOKEN_TTL_MS = 60 * 60 * 1000;
const REFRESH_TOKEN_TTL_MS = 30 * 24 * 60 * 60 * 1000;
const ACCESS_TOKEN_TTL = "7d";
const GENERIC_FORGOT_PASSWORD_MESSAGE =
  "If an account exists for that email, a reset link has been sent.";

const APPLE_JWKS_URI = new URL("https://appleid.apple.com/auth/keys");
const APPLE_ISSUER = "https://appleid.apple.com";
const DEFAULT_APPLE_BUNDLE_ID = "com.poolbright.app";
const appleJWKS = createRemoteJWKSet(APPLE_JWKS_URI);

const APPLE_VERIFY_RECEIPT_PROD_URL = "https://buy.itunes.apple.com/verifyReceipt";
const APPLE_VERIFY_RECEIPT_SANDBOX_URL = "https://sandbox.itunes.apple.com/verifyReceipt";
const PRO_PRODUCT_IDS = new Set(["com.poolbright.pro.monthly", "com.poolbright.pro.yearly"]);
const DEFAULT_MANUAL_COMP_REDEEM_CODE = "424242";
const DEFAULT_MANUAL_COMP_REDEEM_REASON = "Tester invite access";

const AUTH_RATE_LIMIT_WINDOW_MS = 15 * 60 * 1000;
const SIGNUP_RATE_LIMIT = 8;
const LOGIN_RATE_LIMIT = 10;
const APPLE_SIGNIN_RATE_LIMIT = 10;
const FORGOT_PASSWORD_RATE_LIMIT = 5;
const RESET_PASSWORD_RATE_LIMIT = 10;
const REFRESH_RATE_LIMIT = 30;
const RECEIPT_SYNC_RATE_LIMIT = 20;
const REDEEM_CODE_RATE_LIMIT = 10;
const PROFILE_UPDATE_RATE_LIMIT = 20;
const RATE_LIMIT_STORE_SOFT_MAX = 5000;

const MAX_RECEIPT_BYTES = 128_000;
const MAX_DISPLAY_NAME_LENGTH = 60;

type Env = {
  Bindings: {
    JWT_SECRET: string;
    DATABASE_URL: string;
    RESEND_API_KEY: string;
    RESEND_FROM_EMAIL: string;
    RESET_PASSWORD_URL_BASE: string;
    APPLE_SHARED_SECRET?: string;
    APPLE_BUNDLE_ID?: string;
    MANUAL_COMP_REDEEM_CODE?: string;
    MANUAL_COMP_REDEEM_REASON?: string;
  };
  Variables: {
    userId: string;
    tokenJti: string;
    tokenExpiresAt: number;
  };
};

const auth = new Hono<Env>();

type UserRow = typeof users.$inferSelect;
type RefreshTokenRow = typeof refreshTokens.$inferSelect;

type RateLimitEntry = {
  count: number;
  resetAt: number;
};

// In-memory, best-effort limiter (per isolate) to reduce credential stuffing volume.
const authRateLimitStore = new Map<string, RateLimitEntry>();

function getClientIp(c: Context<Env>): string {
  const cfIp = c.req.header("CF-Connecting-IP");
  if (cfIp && cfIp.trim().length > 0) {
    return cfIp.trim();
  }

  const forwardedFor = c.req.header("X-Forwarded-For");
  if (forwardedFor) {
    const firstHop = forwardedFor.split(",")[0]?.trim();
    if (firstHop) {
      return firstHop;
    }
  }

  return "unknown";
}

function cleanupRateLimitStore(now: number): void {
  if (authRateLimitStore.size <= RATE_LIMIT_STORE_SOFT_MAX) {
    return;
  }

  for (const [key, entry] of authRateLimitStore) {
    if (entry.resetAt <= now) {
      authRateLimitStore.delete(key);
    }
  }

  if (authRateLimitStore.size <= RATE_LIMIT_STORE_SOFT_MAX) {
    return;
  }

  const overflow = authRateLimitStore.size - RATE_LIMIT_STORE_SOFT_MAX;
  let removed = 0;
  for (const key of authRateLimitStore.keys()) {
    authRateLimitStore.delete(key);
    removed += 1;
    if (removed >= overflow) {
      break;
    }
  }
}

function applyRateLimit(
  c: Context<Env>,
  scope: string,
  limit: number,
  windowMs = AUTH_RATE_LIMIT_WINDOW_MS
): Response | null {
  const now = Date.now();
  cleanupRateLimitStore(now);

  const key = `${scope}:${getClientIp(c)}`;
  const existing = authRateLimitStore.get(key);

  let entry: RateLimitEntry;
  if (!existing || existing.resetAt <= now) {
    entry = { count: 1, resetAt: now + windowMs };
  } else {
    entry = { count: existing.count + 1, resetAt: existing.resetAt };
  }

  authRateLimitStore.set(key, entry);

  const remaining = Math.max(0, limit - entry.count);
  const resetEpochSeconds = Math.ceil(entry.resetAt / 1000);
  c.header("X-RateLimit-Limit", String(limit));
  c.header("X-RateLimit-Remaining", String(remaining));
  c.header("X-RateLimit-Reset", String(resetEpochSeconds));

  if (entry.count > limit) {
    const retryAfterSeconds = Math.max(1, Math.ceil((entry.resetAt - now) / 1000));
    c.header("Retry-After", String(retryAfterSeconds));
    return c.json({ error: "Too many requests. Please try again later." }, 429);
  }

  return null;
}

function readRawString(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): string | null {
  const value = body[key] ?? (snakeKey ? body[snakeKey] : undefined);
  return typeof value === "string" ? value : null;
}

function readTrimmedString(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): string | null {
  const value = readRawString(body, key, snakeKey);
  if (!value) {
    return null;
  }
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function normalizeRedeemCode(code: string): string {
  return code.replace(/[\s-]/g, "").toUpperCase();
}

function isUniqueConstraintError(error: unknown): boolean {
  if (!(error instanceof Error)) {
    return false;
  }
  const message = error.message.toLowerCase();
  return message.includes("duplicate key") || message.includes("unique constraint");
}

function buildResetUrl(base: string, token: string): string {
  if (base.includes("{token}")) {
    return base.replace("{token}", encodeURIComponent(token));
  }
  const separator = base.includes("?") ? "&" : "?";
  return `${base}${separator}token=${encodeURIComponent(token)}`;
}

function toPublicUser(user: UserRow) {
  const entitlements = resolveEffectiveEntitlements(user);
  return {
    id: user.id,
    email: user.email,
    displayName: user.displayName,
    manualComp: entitlements.manualComp,
    manualCompReason: entitlements.manualCompReason,
    manualCompExpiresAt: entitlements.manualCompExpiresAt,
    appStoreActive: entitlements.appStoreActive,
    appStoreProductId: entitlements.appStoreProductId,
    appStoreExpiresAt: entitlements.appStoreExpiresAt,
    appStoreEnvironment: entitlements.appStoreEnvironment,
    hasProAccess: entitlements.hasProAccess,
    accessTier: entitlements.accessTier,
  };
}

function buildEntitlementsPayload(user: UserRow) {
  const entitlements = resolveEffectiveEntitlements(user);
  return {
    entitlements,
    ...entitlements,
  };
}

function buildAuthPayload(user: UserRow, accessToken: string, refreshToken: string) {
  return {
    token: accessToken,
    accessToken,
    refreshToken,
    user: toPublicUser(user),
  };
}

async function issueAccessToken(
  userId: string,
  jwtSecret: string
): Promise<{ token: string; jti: string; expiresAt: Date }> {
  const secret = new TextEncoder().encode(jwtSecret);
  const jti = crypto.randomUUID();
  const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
  const token = await new SignJWT({ sub: userId, jti, tokenType: "access" })
    .setProtectedHeader({ alg: "HS256" })
    .setIssuedAt()
    .setExpirationTime(ACCESS_TOKEN_TTL)
    .sign(secret);

  return { token, jti, expiresAt };
}

async function createRefreshTokenForUser(
  db: ReturnType<typeof createDb>,
  userId: string,
  now = new Date()
): Promise<string> {
  const refreshToken = generateSessionToken();
  const refreshTokenHash = await sha256Hex(refreshToken);
  const expiresAt = new Date(now.getTime() + REFRESH_TOKEN_TTL_MS);

  await db.insert(refreshTokens).values({
    userId,
    tokenHash: refreshTokenHash,
    expiresAt,
    createdAt: now,
    updatedAt: now,
  });

  return refreshToken;
}

async function rotateRefreshToken(
  db: ReturnType<typeof createDb>,
  tokenRow: RefreshTokenRow,
  now = new Date()
): Promise<string | null> {
  const nextRefreshToken = generateSessionToken();
  const nextRefreshTokenHash = await sha256Hex(nextRefreshToken);
  const nextExpiresAt = new Date(now.getTime() + REFRESH_TOKEN_TTL_MS);

  const updatedRows = await db
    .update(refreshTokens)
    .set({
      revokedAt: now,
      replacedByTokenHash: nextRefreshTokenHash,
      updatedAt: now,
    })
    .where(and(eq(refreshTokens.id, tokenRow.id), isNull(refreshTokens.revokedAt)))
    .returning({ id: refreshTokens.id });

  if (updatedRows.length === 0) {
    return null;
  }

  await db.insert(refreshTokens).values({
    userId: tokenRow.userId,
    tokenHash: nextRefreshTokenHash,
    expiresAt: nextExpiresAt,
    createdAt: now,
    updatedAt: now,
  });

  return nextRefreshToken;
}

async function issueAuthSession(
  db: ReturnType<typeof createDb>,
  userId: string,
  jwtSecret: string
): Promise<{ accessToken: string; refreshToken: string }> {
  const accessToken = await issueAccessToken(userId, jwtSecret);
  const refreshToken = await createRefreshTokenForUser(db, userId);
  return {
    accessToken: accessToken.token,
    refreshToken,
  };
}

async function revokeAllRefreshTokens(
  db: ReturnType<typeof createDb>,
  userId: string,
  now = new Date()
): Promise<void> {
  await db
    .update(refreshTokens)
    .set({ revokedAt: now, updatedAt: now })
    .where(and(eq(refreshTokens.userId, userId), isNull(refreshTokens.revokedAt)));
}

async function revokeAccessToken(
  db: ReturnType<typeof createDb>,
  userId: string,
  jti: string,
  tokenExpiresAtSeconds: number,
  now = new Date()
): Promise<void> {
  await db
    .insert(revokedAccessTokens)
    .values({
      jti,
      userId,
      expiresAt: new Date(tokenExpiresAtSeconds * 1000),
      revokedAt: now,
    })
    .onConflictDoNothing();
}

async function verifyAppleIdentityToken(identityToken: string, audience: string): Promise<string> {
  const { payload } = await jwtVerify(identityToken, appleJWKS, {
    issuer: APPLE_ISSUER,
    audience,
    algorithms: ["RS256"],
  });
  if (!payload.sub || typeof payload.sub !== "string") {
    throw new Error("Apple identity token missing subject claim");
  }
  return payload.sub;
}

type AppleReceiptLineItem = {
  product_id?: string;
  expires_date_ms?: string;
  original_transaction_id?: string;
  cancellation_date_ms?: string;
};

type AppleVerifyReceiptResponse = {
  status: number;
  environment?: string;
  receipt?: {
    bundle_id?: string;
    in_app?: AppleReceiptLineItem[];
  };
  latest_receipt_info?: AppleReceiptLineItem[];
};

async function verifyReceiptAtEndpoint(
  endpoint: string,
  receiptData: string,
  sharedSecret: string
): Promise<AppleVerifyReceiptResponse> {
  const response = await fetch(endpoint, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      "receipt-data": receiptData,
      password: sharedSecret,
      "exclude-old-transactions": true,
    }),
  });

  const payload = (await response.json()) as AppleVerifyReceiptResponse;
  return payload;
}

async function verifyAppStoreReceipt(
  receiptData: string,
  sharedSecret: string
): Promise<AppleVerifyReceiptResponse> {
  const production = await verifyReceiptAtEndpoint(
    APPLE_VERIFY_RECEIPT_PROD_URL,
    receiptData,
    sharedSecret
  );

  // Status 21007 means this is a sandbox receipt sent to production.
  if (production.status === 21007) {
    return verifyReceiptAtEndpoint(APPLE_VERIFY_RECEIPT_SANDBOX_URL, receiptData, sharedSecret);
  }

  return production;
}

function resolveSubscriptionFromReceipt(response: AppleVerifyReceiptResponse): {
  appStoreProductId: string | null;
  appStoreOriginalTransactionId: string | null;
  appStoreExpiresAt: Date | null;
  appStoreEnvironment: string | null;
} {
  const candidates = response.latest_receipt_info ?? response.receipt?.in_app ?? [];

  let bestMatch: {
    productId: string;
    originalTransactionId: string | null;
    expiresAt: Date;
  } | null = null;

  for (const candidate of candidates) {
    if (!candidate.product_id || !PRO_PRODUCT_IDS.has(candidate.product_id)) {
      continue;
    }

    if (candidate.cancellation_date_ms) {
      const canceledAt = Number.parseInt(candidate.cancellation_date_ms, 10);
      if (Number.isFinite(canceledAt) && canceledAt > 0) {
        continue;
      }
    }

    const expiresAtMs = Number.parseInt(candidate.expires_date_ms ?? "", 10);
    if (!Number.isFinite(expiresAtMs) || expiresAtMs <= 0) {
      continue;
    }

    const expiresAt = new Date(expiresAtMs);
    if (!bestMatch || bestMatch.expiresAt < expiresAt) {
      bestMatch = {
        productId: candidate.product_id,
        originalTransactionId: candidate.original_transaction_id ?? null,
        expiresAt,
      };
    }
  }

  return {
    appStoreProductId: bestMatch?.productId ?? null,
    appStoreOriginalTransactionId: bestMatch?.originalTransactionId ?? null,
    appStoreExpiresAt: bestMatch?.expiresAt ?? null,
    appStoreEnvironment: response.environment ?? null,
  };
}

auth.post("/apple", async (c) => {
  const rateLimitResponse = applyRateLimit(c, "apple-signin", APPLE_SIGNIN_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const appleUserId = readTrimmedString(body, "appleUserId", "apple_user_id");
  if (!appleUserId) {
    return c.json({ error: "appleUserId is required" }, 400);
  }

  const identityToken = readRawString(body, "identityToken", "identity_token");
  if (!identityToken) {
    return c.json({ error: "identityToken is required" }, 400);
  }

  const expectedAudience = c.env.APPLE_BUNDLE_ID ?? DEFAULT_APPLE_BUNDLE_ID;

  let verifiedAppleUserId: string;
  try {
    verifiedAppleUserId = await verifyAppleIdentityToken(identityToken, expectedAudience);
  } catch (err) {
    if (err instanceof joseErrors.JWTExpired) {
      return c.json({ error: "Apple identity token has expired" }, 401);
    }
    if (err instanceof joseErrors.JWTClaimValidationFailed) {
      return c.json({ error: "Apple identity token claim validation failed" }, 401);
    }
    if (err instanceof joseErrors.JWSSignatureVerificationFailed) {
      return c.json({ error: "Apple identity token signature verification failed" }, 401);
    }
    console.error("Apple token verification error:", err);
    return c.json({ error: "Apple identity token verification failed" }, 401);
  }

  if (verifiedAppleUserId !== appleUserId) {
    return c.json({ error: "appleUserId does not match identity token subject" }, 401);
  }

  const email = readTrimmedString(body, "email");
  const displayName = readTrimmedString(body, "displayName", "display_name");
  const db = createDb(c.env.DATABASE_URL);

  let [user] = await db
    .select()
    .from(users)
    .where(eq(users.appleUserId, appleUserId))
    .limit(1);

  if (!user && email) {
    const [userByEmail] = await db.select().from(users).where(eq(users.email, email)).limit(1);
    if (userByEmail) {
      if (userByEmail.appleUserId && userByEmail.appleUserId !== appleUserId) {
        return c.json({ error: "Email is already linked to a different Apple account" }, 409);
      }
      const [linkedUser] = await db
        .update(users)
        .set({
          appleUserId,
          displayName: userByEmail.displayName ?? displayName ?? null,
          updatedAt: new Date(),
        })
        .where(eq(users.id, userByEmail.id))
        .returning();
      user = linkedUser;
    }
  }

  if (!user) {
    try {
      const [newUser] = await db
        .insert(users)
        .values({
          appleUserId,
          email: email ?? null,
          displayName: displayName ?? null,
        })
        .returning();
      user = newUser;
    } catch (error) {
      if (isUniqueConstraintError(error)) {
        return c.json(
          { error: "An account with this email already exists. Sign in with email first, then retry Apple sign-in." },
          409
        );
      }
      throw error;
    }
  }

  const session = await issueAuthSession(db, user.id, c.env.JWT_SECRET);

  return c.json(buildAuthPayload(user, session.accessToken, session.refreshToken));
});

auth.post("/signup", async (c) => {
  const rateLimitResponse = applyRateLimit(c, "signup", SIGNUP_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const emailRaw = readTrimmedString(body, "email");
  const password = readRawString(body, "password");
  const displayName = readTrimmedString(body, "displayName", "display_name");

  if (!emailRaw || !password) {
    return c.json({ error: "email and password are required" }, 400);
  }

  const email = normalizeEmail(emailRaw);
  if (!isValidEmail(email)) {
    return c.json({ error: "Invalid email address" }, 400);
  }

  if (password.length < MIN_PASSWORD_LENGTH) {
    return c.json(
      { error: `Password must be at least ${MIN_PASSWORD_LENGTH} characters` },
      400
    );
  }

  const db = createDb(c.env.DATABASE_URL);
  const [existingUser] = await db
    .select({ id: users.id })
    .from(users)
    .where(eq(users.email, email))
    .limit(1);

  if (existingUser) {
    return c.json({ error: "An account with this email already exists" }, 409);
  }

  const passwordHash = await hashPassword(password);
  const [user] = await db
    .insert(users)
    .values({
      email,
      displayName: displayName ?? null,
      passwordHash,
      passwordUpdatedAt: new Date(),
      updatedAt: new Date(),
    })
    .returning();

  const session = await issueAuthSession(db, user.id, c.env.JWT_SECRET);
  return c.json(buildAuthPayload(user, session.accessToken, session.refreshToken), 201);
});

auth.post("/login", async (c) => {
  const rateLimitResponse = applyRateLimit(c, "login", LOGIN_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const emailRaw = readTrimmedString(body, "email");
  const password = readRawString(body, "password");

  if (!emailRaw || !password) {
    return c.json({ error: "email and password are required" }, 400);
  }

  const email = normalizeEmail(emailRaw);
  const db = createDb(c.env.DATABASE_URL);
  const [user] = await db.select().from(users).where(eq(users.email, email)).limit(1);

  if (!user || !user.passwordHash) {
    return c.json({ error: "Invalid email or password" }, 401);
  }

  const validPassword = await verifyPassword(password, user.passwordHash);
  if (!validPassword) {
    return c.json({ error: "Invalid email or password" }, 401);
  }

  const session = await issueAuthSession(db, user.id, c.env.JWT_SECRET);
  return c.json(buildAuthPayload(user, session.accessToken, session.refreshToken));
});

auth.post("/refresh", async (c) => {
  const rateLimitResponse = applyRateLimit(c, "refresh", REFRESH_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const refreshToken = readRawString(body, "refreshToken", "refresh_token");
  if (!refreshToken) {
    return c.json({ error: "refreshToken is required" }, 400);
  }

  const db = createDb(c.env.DATABASE_URL);
  const now = new Date();
  const refreshTokenHash = await sha256Hex(refreshToken);

  const [tokenRow] = await db
    .select()
    .from(refreshTokens)
    .where(eq(refreshTokens.tokenHash, refreshTokenHash))
    .limit(1);

  if (!tokenRow) {
    return c.json({ error: "Invalid refresh token" }, 401);
  }

  if (tokenRow.revokedAt) {
    // Token replay attempt: revoke all active refresh tokens for this account.
    await revokeAllRefreshTokens(db, tokenRow.userId, now);
    return c.json({ error: "Refresh token reuse detected" }, 401);
  }

  if (tokenRow.expiresAt <= now) {
    return c.json({ error: "Refresh token has expired" }, 401);
  }

  const [user] = await db.select().from(users).where(eq(users.id, tokenRow.userId)).limit(1);
  if (!user) {
    return c.json({ error: "Account not found" }, 404);
  }

  const nextRefreshToken = await rotateRefreshToken(db, tokenRow, now);
  if (!nextRefreshToken) {
    await revokeAllRefreshTokens(db, tokenRow.userId, now);
    return c.json({ error: "Refresh token reuse detected" }, 401);
  }

  const nextAccessToken = await issueAccessToken(user.id, c.env.JWT_SECRET);

  return c.json(buildAuthPayload(user, nextAccessToken.token, nextRefreshToken));
});

auth.post("/logout", authMiddleware, async (c) => {
  const userId = c.get("userId");
  const tokenJti = c.get("tokenJti");
  const tokenExpiresAt = c.get("tokenExpiresAt");
  const db = createDb(c.env.DATABASE_URL);
  const now = new Date();

  await revokeAccessToken(db, userId, tokenJti, tokenExpiresAt, now);
  await revokeAllRefreshTokens(db, userId, now);

  return c.json({ success: true });
});

auth.post("/forgot-password", async (c) => {
  const rateLimitResponse = applyRateLimit(c, "forgot-password", FORGOT_PASSWORD_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const emailRaw = readTrimmedString(body, "email");
  if (!emailRaw) {
    return c.json({ error: "email is required" }, 400);
  }

  const email = normalizeEmail(emailRaw);
  if (!isValidEmail(email)) {
    return c.json({ error: "Invalid email address" }, 400);
  }

  const db = createDb(c.env.DATABASE_URL);
  const [user] = await db.select().from(users).where(eq(users.email, email)).limit(1);

  if (!user || !user.email) {
    return c.json({ message: GENERIC_FORGOT_PASSWORD_MESSAGE });
  }

  if (!c.env.RESEND_API_KEY || !c.env.RESEND_FROM_EMAIL || !c.env.RESET_PASSWORD_URL_BASE) {
    return c.json({ error: "Password reset email service is not configured" }, 500);
  }

  const resetToken = generateResetToken();
  const resetTokenHash = await sha256Hex(resetToken);
  const resetTokenExpiresAt = new Date(Date.now() + RESET_TOKEN_TTL_MS);

  await db
    .update(users)
    .set({
      resetTokenHash,
      resetTokenExpiresAt,
      updatedAt: new Date(),
    })
    .where(eq(users.id, user.id));

  const resetUrl = buildResetUrl(c.env.RESET_PASSWORD_URL_BASE, resetToken);
  await sendPasswordResetEmail({
    resendApiKey: c.env.RESEND_API_KEY,
    fromEmail: c.env.RESEND_FROM_EMAIL,
    toEmail: user.email,
    resetUrl,
    displayName: user.displayName ?? undefined,
  });

  return c.json({ message: GENERIC_FORGOT_PASSWORD_MESSAGE });
});

auth.post("/reset-password", async (c) => {
  const rateLimitResponse = applyRateLimit(c, "reset-password", RESET_PASSWORD_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const resetToken = readRawString(body, "token");
  const newPassword = readRawString(body, "newPassword", "new_password");

  if (!resetToken || !newPassword) {
    return c.json({ error: "token and newPassword are required" }, 400);
  }

  if (newPassword.length < MIN_PASSWORD_LENGTH) {
    return c.json(
      { error: `Password must be at least ${MIN_PASSWORD_LENGTH} characters` },
      400
    );
  }

  const resetTokenHash = await sha256Hex(resetToken);
  const db = createDb(c.env.DATABASE_URL);
  const now = new Date();

  const [user] = await db
    .select()
    .from(users)
    .where(
      and(eq(users.resetTokenHash, resetTokenHash), gte(users.resetTokenExpiresAt, now))
    )
    .limit(1);

  if (!user) {
    return c.json({ error: "Invalid or expired reset token" }, 400);
  }

  const passwordHash = await hashPassword(newPassword);
  const [updatedUser] = await db
    .update(users)
    .set({
      passwordHash,
      passwordUpdatedAt: now,
      resetTokenHash: null,
      resetTokenExpiresAt: null,
      updatedAt: now,
    })
    .where(eq(users.id, user.id))
    .returning();

  await revokeAllRefreshTokens(db, updatedUser.id, now);

  const session = await issueAuthSession(db, updatedUser.id, c.env.JWT_SECRET);
  return c.json(buildAuthPayload(updatedUser, session.accessToken, session.refreshToken));
});

auth.post("/receipt/ios", authMiddleware, async (c) => {
  const rateLimitResponse = applyRateLimit(c, "receipt-sync", RECEIPT_SYNC_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const receiptData = readRawString(body, "receiptData", "receipt_data");
  if (!receiptData) {
    return c.json({ error: "receiptData is required" }, 400);
  }

  if (receiptData.length > MAX_RECEIPT_BYTES * 2) {
    return c.json({ error: "receiptData is too large" }, 400);
  }

  const sharedSecret = c.env.APPLE_SHARED_SECRET;
  if (!sharedSecret) {
    return c.json({ error: "Receipt validation is not configured" }, 500);
  }

  const userId = c.get("userId");
  const verifiedReceipt = await verifyAppStoreReceipt(receiptData, sharedSecret);
  if (verifiedReceipt.status !== 0) {
    return c.json(
      {
        error: "Receipt validation failed",
        status: verifiedReceipt.status,
      },
      400
    );
  }

  const expectedBundleId = c.env.APPLE_BUNDLE_ID ?? DEFAULT_APPLE_BUNDLE_ID;
  const actualBundleId = verifiedReceipt.receipt?.bundle_id;
  if (actualBundleId && actualBundleId !== expectedBundleId) {
    return c.json({ error: "Receipt bundle identifier mismatch" }, 400);
  }

  const db = createDb(c.env.DATABASE_URL);
  const now = new Date();
  const subscription = resolveSubscriptionFromReceipt(verifiedReceipt);

  const [updatedUser] = await db
    .update(users)
    .set({
      appStoreOriginalTransactionId: subscription.appStoreOriginalTransactionId,
      appStoreProductId: subscription.appStoreProductId,
      appStoreExpiresAt: subscription.appStoreExpiresAt,
      appStoreEnvironment: subscription.appStoreEnvironment,
      appStoreLastVerifiedAt: now,
      updatedAt: now,
    })
    .where(eq(users.id, userId))
    .returning();

  if (!updatedUser) {
    return c.json({ error: "Account not found" }, 404);
  }

  return c.json(buildEntitlementsPayload(updatedUser));
});

auth.get("/entitlements", authMiddleware, async (c) => {
  const userId = c.get("userId");
  const db = createDb(c.env.DATABASE_URL);

  const [user] = await db
    .select()
    .from(users)
    .where(eq(users.id, userId))
    .limit(1);

  if (!user) {
    return c.json({ error: "Account not found" }, 404);
  }

  return c.json(buildEntitlementsPayload(user));
});

auth.post("/redeem-code", authMiddleware, async (c) => {
  const rateLimitResponse = applyRateLimit(c, "redeem-code", REDEEM_CODE_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const code = readTrimmedString(body, "code", "redeem_code");
  if (!code) {
    return c.json({ error: "Code is required" }, 400);
  }

  const expectedCode = normalizeRedeemCode(
    c.env.MANUAL_COMP_REDEEM_CODE ?? DEFAULT_MANUAL_COMP_REDEEM_CODE
  );
  if (normalizeRedeemCode(code) !== expectedCode) {
    return c.json({ error: "Invalid invite code" }, 400);
  }

  const userId = c.get("userId");
  const db = createDb(c.env.DATABASE_URL);
  const now = new Date();

  const [user] = await db
    .select()
    .from(users)
    .where(eq(users.id, userId))
    .limit(1);

  if (!user) {
    return c.json({ error: "Account not found" }, 404);
  }

  const entitlements = resolveEffectiveEntitlements(user, now);
  if (entitlements.manualComp) {
    return c.json({
      message: "Invite access is already active on this account.",
      ...buildEntitlementsPayload(user),
    });
  }

  const reason = c.env.MANUAL_COMP_REDEEM_REASON?.trim() || DEFAULT_MANUAL_COMP_REDEEM_REASON;
  const [updatedUser] = await db
    .update(users)
    .set({
      manualComp: true,
      manualCompReason: reason,
      manualCompExpiresAt: null,
      updatedAt: now,
    })
    .where(eq(users.id, userId))
    .returning();

  if (!updatedUser) {
    return c.json({ error: "Account not found" }, 404);
  }

  return c.json({
    message: "Invite access redeemed. Complimentary Pro is now active.",
    ...buildEntitlementsPayload(updatedUser),
  });
});

auth.patch("/profile", authMiddleware, async (c) => {
  const rateLimitResponse = applyRateLimit(c, "profile-update", PROFILE_UPDATE_RATE_LIMIT);
  if (rateLimitResponse) {
    return rateLimitResponse;
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const rawDisplayName = body.displayName ?? body.display_name;
  if (typeof rawDisplayName !== "string") {
    return c.json({ error: "displayName must be a string" }, 400);
  }

  const displayName = rawDisplayName.trim();
  if (displayName.length < 2) {
    return c.json({ error: "Display name must be at least 2 characters" }, 400);
  }
  if (displayName.length > MAX_DISPLAY_NAME_LENGTH) {
    return c.json({ error: `Display name must be at most ${MAX_DISPLAY_NAME_LENGTH} characters` }, 400);
  }

  const userId = c.get("userId");
  const db = createDb(c.env.DATABASE_URL);
  const now = new Date();

  const [updatedUser] = await db
    .update(users)
    .set({
      displayName,
      updatedAt: now,
    })
    .where(eq(users.id, userId))
    .returning();

  if (!updatedUser) {
    return c.json({ error: "Account not found" }, 404);
  }

  return c.json({ user: toPublicUser(updatedUser) });
});

auth.delete("/account", authMiddleware, async (c) => {
  const userId = c.get("userId");
  const db = createDb(c.env.DATABASE_URL);

  const [user] = await db
    .select({ id: users.id })
    .from(users)
    .where(eq(users.id, userId))
    .limit(1);

  if (!user) {
    return c.json({ error: "Account not found" }, 404);
  }

  await db.delete(users).where(eq(users.id, userId));
  return c.body(null, 204);
});

export default auth;
