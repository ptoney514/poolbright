import { Context, Next } from "hono";
import { eq } from "drizzle-orm";
import { jwtVerify } from "jose";
import { createDb } from "../db";
import { revokedAccessTokens } from "../db/schema";

type Env = {
  Bindings: {
    JWT_SECRET: string;
    DATABASE_URL: string;
  };
  Variables: {
    userId: string;
    tokenJti: string;
    tokenExpiresAt: number;
  };
};

export async function authMiddleware(c: Context<Env>, next: Next) {
  const authHeader = c.req.header("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return c.json({ error: "Missing or invalid Authorization header" }, 401);
  }

  const token = authHeader.slice(7);

  try {
    const secret = new TextEncoder().encode(c.env.JWT_SECRET);
    const { payload } = await jwtVerify(token, secret, {
      algorithms: ["HS256"],
    });

    if (typeof payload.sub !== "string" || payload.sub.length === 0) {
      return c.json({ error: "Invalid token: missing subject" }, 401);
    }
    if (typeof payload.jti !== "string" || payload.jti.length === 0) {
      return c.json({ error: "Invalid token: missing jti" }, 401);
    }
    if (payload.tokenType !== "access") {
      return c.json({ error: "Invalid token: unexpected type" }, 401);
    }
    if (typeof payload.exp !== "number") {
      return c.json({ error: "Invalid token: missing expiration" }, 401);
    }

    const db = createDb(c.env.DATABASE_URL);
    const [revoked] = await db
      .select({ jti: revokedAccessTokens.jti })
      .from(revokedAccessTokens)
      .where(eq(revokedAccessTokens.jti, payload.jti))
      .limit(1);
    if (revoked) {
      return c.json({ error: "Token has been revoked" }, 401);
    }

    c.set("userId", payload.sub);
    c.set("tokenJti", payload.jti);
    c.set("tokenExpiresAt", payload.exp);
    await next();
  } catch {
    return c.json({ error: "Invalid or expired token" }, 401);
  }
}
