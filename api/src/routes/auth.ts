import { Hono } from "hono";
import { SignJWT } from "jose";
import { eq } from "drizzle-orm";
import { createDb } from "../db";
import { users } from "../db/schema";

type Env = {
  Bindings: {
    JWT_SECRET: string;
    DATABASE_URL: string;
  };
};

const auth = new Hono<Env>();

auth.post("/apple", async (c) => {
  const body = await c.req.json<{
    appleUserId: string;
    email?: string;
    displayName?: string;
  }>();

  if (!body.appleUserId) {
    return c.json({ error: "appleUserId is required" }, 400);
  }

  const db = createDb(c.env.DATABASE_URL);

  // Find or create user
  let [user] = await db
    .select()
    .from(users)
    .where(eq(users.appleUserId, body.appleUserId))
    .limit(1);

  if (!user) {
    const [newUser] = await db
      .insert(users)
      .values({
        appleUserId: body.appleUserId,
        email: body.email ?? null,
        displayName: body.displayName ?? null,
      })
      .returning();
    user = newUser;
  }

  // Generate JWT
  const secret = new TextEncoder().encode(c.env.JWT_SECRET);
  const token = await new SignJWT({ sub: user.id })
    .setProtectedHeader({ alg: "HS256" })
    .setIssuedAt()
    .setExpirationTime("30d")
    .sign(secret);

  return c.json({
    token,
    user: {
      id: user.id,
      email: user.email,
      displayName: user.displayName,
    },
  });
});

export default auth;
