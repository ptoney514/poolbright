import { Hono } from "hono";
import { eq, desc, and, sql } from "drizzle-orm";
import { createDb } from "../db";
import { readings, pools } from "../db/schema";
import { requireProEntitlement } from "../middleware/entitlements";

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

const readingRoutes = new Hono<Env>();

function hasKey(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): boolean {
  if (Object.prototype.hasOwnProperty.call(body, key)) {
    return true;
  }
  if (snakeKey) {
    return Object.prototype.hasOwnProperty.call(body, snakeKey);
  }
  return false;
}

function readValue(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): unknown {
  if (Object.prototype.hasOwnProperty.call(body, key)) {
    return body[key];
  }
  if (snakeKey && Object.prototype.hasOwnProperty.call(body, snakeKey)) {
    return body[snakeKey];
  }
  return undefined;
}

function readNumber(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): number | null {
  const value = readValue(body, key, snakeKey);
  if (value === null) {
    return null;
  }
  if (typeof value === "number" && Number.isFinite(value)) {
    return value;
  }
  if (typeof value === "string" && value.trim().length > 0) {
    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : null;
  }
  return null;
}

function readString(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): string | null {
  const value = readValue(body, key, snakeKey);
  if (value === null) {
    return null;
  }
  if (typeof value !== "string") {
    return null;
  }
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function readObject(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): Record<string, unknown> | null {
  const value = readValue(body, key, snakeKey);
  if (value === null) {
    return null;
  }
  if (value && typeof value === "object" && !Array.isArray(value)) {
    return value as Record<string, unknown>;
  }
  return null;
}

// GET /pools/:id/readings — list readings for a pool (with pagination)
readingRoutes.get("/pools/:id/readings", async (c) => {
  const userId = c.get("userId");
  const poolId = c.req.param("id");
  const page = parseInt(c.req.query("page") ?? "1", 10);
  const limit = Math.min(parseInt(c.req.query("limit") ?? "20", 10), 100);
  const offset = (page - 1) * limit;

  const db = createDb(c.env.DATABASE_URL);

  // Verify pool belongs to user
  const [pool] = await db
    .select()
    .from(pools)
    .where(and(eq(pools.id, poolId), eq(pools.userId, userId)))
    .limit(1);

  if (!pool) {
    return c.json({ error: "Pool not found" }, 404);
  }

  const poolReadings = await db
    .select()
    .from(readings)
    .where(eq(readings.poolId, poolId))
    .orderBy(desc(readings.createdAt))
    .limit(limit)
    .offset(offset);

  const [{ count }] = await db
    .select({ count: sql<number>`count(*)::int` })
    .from(readings)
    .where(eq(readings.poolId, poolId));

  return c.json({
    readings: poolReadings,
    pagination: {
      page,
      limit,
      total: count,
      totalPages: Math.ceil(count / limit),
    },
  });
});

// POST /pools/:id/readings — create a new reading
readingRoutes.post("/pools/:id/readings", requireProEntitlement, async (c) => {
  const userId = c.get("userId");
  const poolId = c.req.param("id");

  const db = createDb(c.env.DATABASE_URL);

  // Verify pool belongs to user
  const [pool] = await db
    .select()
    .from(pools)
    .where(and(eq(pools.id, poolId), eq(pools.userId, userId)))
    .limit(1);

  if (!pool) {
    return c.json({ error: "Pool not found" }, 404);
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const [reading] = await db
    .insert(readings)
    .values({
      poolId,
      fc: readNumber(body, "fc"),
      ph: readNumber(body, "ph"),
      ta: readNumber(body, "ta"),
      cya: readNumber(body, "cya"),
      ch: readNumber(body, "ch"),
      tempF: readNumber(body, "tempF", "temp_f"),
      waterClarity: readString(body, "waterClarity", "water_clarity"),
      dosageOutput: readObject(body, "dosageOutput", "dosage_output"),
      userRating: readNumber(body, "userRating", "user_rating"),
      userFeedback: readString(body, "userFeedback", "user_feedback"),
    })
    .returning();

  return c.json({ reading }, 201);
});

// PUT /readings/:id — update a reading (for feedback/rating)
readingRoutes.put("/readings/:id", requireProEntitlement, async (c) => {
  const userId = c.get("userId");
  const readingId = c.req.param("id");

  const db = createDb(c.env.DATABASE_URL);

  // Verify reading belongs to user's pool
  const [existing] = await db
    .select({ reading: readings, pool: pools })
    .from(readings)
    .innerJoin(pools, eq(readings.poolId, pools.id))
    .where(and(eq(readings.id, readingId), eq(pools.userId, userId)))
    .limit(1);

  if (!existing) {
    return c.json({ error: "Reading not found" }, 404);
  }

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const hasFC = hasKey(body, "fc");
  const hasPH = hasKey(body, "ph");
  const hasTA = hasKey(body, "ta");
  const hasCYA = hasKey(body, "cya");
  const hasCH = hasKey(body, "ch");
  const hasTempF = hasKey(body, "tempF", "temp_f");
  const hasWaterClarity = hasKey(body, "waterClarity", "water_clarity");
  const hasDosageOutput = hasKey(body, "dosageOutput", "dosage_output");
  const hasUserRating = hasKey(body, "userRating", "user_rating");
  const hasUserFeedback = hasKey(body, "userFeedback", "user_feedback");

  const [updated] = await db
    .update(readings)
    .set({
      ...(hasFC && { fc: readNumber(body, "fc") }),
      ...(hasPH && { ph: readNumber(body, "ph") }),
      ...(hasTA && { ta: readNumber(body, "ta") }),
      ...(hasCYA && { cya: readNumber(body, "cya") }),
      ...(hasCH && { ch: readNumber(body, "ch") }),
      ...(hasTempF && { tempF: readNumber(body, "tempF", "temp_f") }),
      ...(hasWaterClarity && {
        waterClarity: readString(body, "waterClarity", "water_clarity"),
      }),
      ...(hasDosageOutput && {
        dosageOutput: readObject(body, "dosageOutput", "dosage_output"),
      }),
      ...(hasUserRating && { userRating: readNumber(body, "userRating", "user_rating") }),
      ...(hasUserFeedback && {
        userFeedback: readString(body, "userFeedback", "user_feedback"),
      }),
      updatedAt: new Date(),
    })
    .where(eq(readings.id, readingId))
    .returning();

  return c.json({ reading: updated });
});

export default readingRoutes;
