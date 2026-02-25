import { Hono } from "hono";
import { SignJWT, createRemoteJWKSet, jwtVerify, errors as joseErrors } from "jose";
import { and, eq, gte } from "drizzle-orm";
import { createDb } from "../db";
import { users } from "../db/schema";
import { authMiddleware } from "../middleware/auth";
import {
  generateResetToken,
  hashPassword,
  isValidEmail,
  normalizeEmail,
  sha256Hex,
  verifyPassword,
} from "../lib/auth";
import { sendPasswordResetEmail } from "../lib/email";

const MIN_PASSWORD_LENGTH = 8;
const RESET_TOKEN_TTL_MS = 60 * 60 * 1000;
const GENERIC_FORGOT_PASSWORD_MESSAGE =
  "If an account exists for that email, a reset link has been sent.";

const APPLE_JWKS_URI = new URL("https://appleid.apple.com/auth/keys");
const APPLE_ISSUER = "https://appleid.apple.com";
const APPLE_BUNDLE_ID = "com.poolbright.app";
const appleJWKS = createRemoteJWKSet(APPLE_JWKS_URI);

type Env = {
  Bindings: {
    JWT_SECRET: string;
    DATABASE_URL: string;
    RESEND_API_KEY: string;
    RESEND_FROM_EMAIL: string;
    RESET_PASSWORD_URL_BASE: string;
  };
  Variables: {
    userId: string;
  };
};

const auth = new Hono<Env>();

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

function buildResetUrl(base: string, token: string): string {
  if (base.includes("{token}")) {
    return base.replace("{token}", encodeURIComponent(token));
  }
  const separator = base.includes("?") ? "&" : "?";
  return `${base}${separator}token=${encodeURIComponent(token)}`;
}

function resolveManualCompEntitlement(user: typeof users.$inferSelect, now = new Date()) {
  const isEnabled = Boolean(user.manualComp);
  const expiresAt = user.manualCompExpiresAt;
  const isActive = isEnabled && (!expiresAt || expiresAt > now);

  return {
    manualComp: isActive,
    manualCompReason: isActive ? user.manualCompReason : null,
    manualCompExpiresAt: isActive ? expiresAt : null,
  };
}

function toPublicUser(user: typeof users.$inferSelect) {
  const manualComp = resolveManualCompEntitlement(user);
  return {
    id: user.id,
    email: user.email,
    displayName: user.displayName,
    manualComp: manualComp.manualComp,
    manualCompReason: manualComp.manualCompReason,
    manualCompExpiresAt: manualComp.manualCompExpiresAt,
  };
}

async function issueAuthToken(userId: string, jwtSecret: string): Promise<string> {
  const secret = new TextEncoder().encode(jwtSecret);
  return new SignJWT({ sub: userId })
    .setProtectedHeader({ alg: "HS256" })
    .setIssuedAt()
    .setExpirationTime("30d")
    .sign(secret);
}

async function verifyAppleIdentityToken(identityToken: string): Promise<string> {
  const { payload } = await jwtVerify(identityToken, appleJWKS, {
    issuer: APPLE_ISSUER,
    audience: APPLE_BUNDLE_ID,
    algorithms: ["RS256"],
  });
  if (!payload.sub || typeof payload.sub !== "string") {
    throw new Error("Apple identity token missing subject claim");
  }
  return payload.sub;
}

auth.post("/apple", async (c) => {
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

  let verifiedAppleUserId: string;
  try {
    verifiedAppleUserId = await verifyAppleIdentityToken(identityToken);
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

  // Find or create user
  let [user] = await db
    .select()
    .from(users)
    .where(eq(users.appleUserId, appleUserId))
    .limit(1);

  if (!user) {
    const [newUser] = await db
      .insert(users)
      .values({
        appleUserId,
        email: email ?? null,
        displayName: displayName ?? null,
      })
      .returning();
    user = newUser;
  }

  const token = await issueAuthToken(user.id, c.env.JWT_SECRET);

  return c.json({
    token,
    user: toPublicUser(user),
  });
});

auth.post("/signup", async (c) => {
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

  const token = await issueAuthToken(user.id, c.env.JWT_SECRET);
  return c.json({ token, user: toPublicUser(user) }, 201);
});

auth.post("/login", async (c) => {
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

  const token = await issueAuthToken(user.id, c.env.JWT_SECRET);
  return c.json({ token, user: toPublicUser(user) });
});

auth.post("/forgot-password", async (c) => {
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

  const token = await issueAuthToken(updatedUser.id, c.env.JWT_SECRET);
  return c.json({ token, user: toPublicUser(updatedUser) });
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

  const entitlements = resolveManualCompEntitlement(user);
  return c.json({
    entitlements,
    ...entitlements,
  });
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
