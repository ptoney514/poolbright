import { Context, Next } from "hono";
import { eq } from "drizzle-orm";
import { createDb } from "../db";
import { users } from "../db/schema";
import { resolveEffectiveEntitlements } from "../lib/entitlements";

type Env = {
  Bindings: {
    DATABASE_URL: string;
    JWT_SECRET?: string;
  };
  Variables: {
    userId: string;
    tokenJti: string;
    tokenExpiresAt: number;
  };
};

export async function requireProEntitlement(c: Context<Env>, next: Next) {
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

  const entitlements = resolveEffectiveEntitlements(user);
  if (!entitlements.hasProAccess) {
    return c.json({ error: "Pro entitlement required for cloud sync operations" }, 403);
  }

  await next();
}
