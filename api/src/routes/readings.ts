import { Hono } from "hono";
import { eq, desc, and, sql } from "drizzle-orm";
import { createDb } from "../db";
import { readings, pools } from "../db/schema";

type Env = {
  Bindings: {
    JWT_SECRET: string;
    DATABASE_URL: string;
  };
  Variables: {
    userId: string;
  };
};

const readingRoutes = new Hono<Env>();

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
readingRoutes.post("/pools/:id/readings", async (c) => {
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

  const body = await c.req.json<{
    fc?: number;
    ph?: number;
    ta?: number;
    cya?: number;
    ch?: number;
    tempF?: number;
    waterClarity?: string;
    dosageOutput?: Record<string, unknown>;
    userRating?: number;
    userFeedback?: string;
  }>();

  const [reading] = await db
    .insert(readings)
    .values({
      poolId,
      fc: body.fc ?? null,
      ph: body.ph ?? null,
      ta: body.ta ?? null,
      cya: body.cya ?? null,
      ch: body.ch ?? null,
      tempF: body.tempF ?? null,
      waterClarity: body.waterClarity ?? null,
      dosageOutput: body.dosageOutput ?? null,
      userRating: body.userRating ?? null,
      userFeedback: body.userFeedback ?? null,
    })
    .returning();

  return c.json({ reading }, 201);
});

// PUT /readings/:id — update a reading (for feedback/rating)
readingRoutes.put("/readings/:id", async (c) => {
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

  const body = await c.req.json<{
    fc?: number;
    ph?: number;
    ta?: number;
    cya?: number;
    ch?: number;
    tempF?: number;
    waterClarity?: string;
    dosageOutput?: Record<string, unknown>;
    userRating?: number;
    userFeedback?: string;
  }>();

  const [updated] = await db
    .update(readings)
    .set({
      ...(body.fc !== undefined && { fc: body.fc }),
      ...(body.ph !== undefined && { ph: body.ph }),
      ...(body.ta !== undefined && { ta: body.ta }),
      ...(body.cya !== undefined && { cya: body.cya }),
      ...(body.ch !== undefined && { ch: body.ch }),
      ...(body.tempF !== undefined && { tempF: body.tempF }),
      ...(body.waterClarity !== undefined && {
        waterClarity: body.waterClarity,
      }),
      ...(body.dosageOutput !== undefined && {
        dosageOutput: body.dosageOutput,
      }),
      ...(body.userRating !== undefined && { userRating: body.userRating }),
      ...(body.userFeedback !== undefined && {
        userFeedback: body.userFeedback,
      }),
      updatedAt: new Date(),
    })
    .where(eq(readings.id, readingId))
    .returning();

  return c.json({ reading: updated });
});

export default readingRoutes;
