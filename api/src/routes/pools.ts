import { Hono } from "hono";
import { and, eq } from "drizzle-orm";
import { createDb } from "../db";
import { pools } from "../db/schema";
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

const poolRoutes = new Hono<Env>();

function readString(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): string | null {
  const value = body[key] ?? (snakeKey ? body[snakeKey] : undefined);
  if (typeof value !== "string") {
    return null;
  }
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function readNumber(
  body: Record<string, unknown>,
  key: string,
  snakeKey?: string
): number | null {
  const value = body[key] ?? (snakeKey ? body[snakeKey] : undefined);
  if (typeof value === "number" && Number.isFinite(value)) {
    return value;
  }
  if (typeof value === "string" && value.trim().length > 0) {
    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : null;
  }
  return null;
}

// GET /pools — list all pools for authenticated user
poolRoutes.get("/", async (c) => {
  const userId = c.get("userId");
  const db = createDb(c.env.DATABASE_URL);

  const userPools = await db
    .select()
    .from(pools)
    .where(eq(pools.userId, userId));

  return c.json({ pools: userPools });
});

// POST /pools — create a new pool
poolRoutes.post("/", requireProEntitlement, async (c) => {
  const userId = c.get("userId");
  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const name = readString(body, "name");
  const volumeGallons = readNumber(body, "volumeGallons", "volume_gallons");
  const poolType = readString(body, "poolType", "pool_type");
  const surfaceType = readString(body, "surfaceType", "surface_type");
  const sanitizerType = readString(body, "sanitizerType", "sanitizer_type");
  const locationZip = readString(body, "locationZip", "location_zip");
  const locationCity = readString(body, "locationCity", "location_city");
  const locationState = readString(body, "locationState", "location_state");
  const locationLat = readNumber(body, "locationLat", "location_lat");
  const locationLon = readNumber(body, "locationLon", "location_lon");

  if (!name || volumeGallons === null || volumeGallons <= 0) {
    return c.json({ error: "name and volumeGallons are required" }, 400);
  }

  const db = createDb(c.env.DATABASE_URL);

  const [pool] = await db
    .insert(pools)
    .values({
      userId,
      name,
      volumeGallons: Math.round(volumeGallons),
      poolType: poolType ?? "inground",
      surfaceType: surfaceType ?? "plaster",
      sanitizerType: sanitizerType ?? "chlorine",
      locationZip: locationZip ?? null,
      locationCity: locationCity ?? null,
      locationState: locationState ?? null,
      locationLat: locationLat ?? null,
      locationLon: locationLon ?? null,
    })
    .returning();

  return c.json({ pool }, 201);
});

// PUT /pools/:id — update an existing pool
poolRoutes.put("/:id", requireProEntitlement, async (c) => {
  const userId = c.get("userId");
  const poolId = c.req.param("id");

  let body: Record<string, unknown>;
  try {
    body = await c.req.json<Record<string, unknown>>();
  } catch {
    return c.json({ error: "Invalid JSON body" }, 400);
  }

  const name = readString(body, "name");
  const volumeGallons = readNumber(body, "volumeGallons", "volume_gallons");
  const poolType = readString(body, "poolType", "pool_type");
  const surfaceType = readString(body, "surfaceType", "surface_type");
  const sanitizerType = readString(body, "sanitizerType", "sanitizer_type");
  const locationZip = readString(body, "locationZip", "location_zip");
  const locationCity = readString(body, "locationCity", "location_city");
  const locationState = readString(body, "locationState", "location_state");
  const locationLat = readNumber(body, "locationLat", "location_lat");
  const locationLon = readNumber(body, "locationLon", "location_lon");

  if (!name || volumeGallons === null || volumeGallons <= 0) {
    return c.json({ error: "name and volumeGallons are required" }, 400);
  }

  const db = createDb(c.env.DATABASE_URL);
  const [existing] = await db
    .select({ id: pools.id })
    .from(pools)
    .where(and(eq(pools.id, poolId), eq(pools.userId, userId)))
    .limit(1);

  if (!existing) {
    return c.json({ error: "Pool not found" }, 404);
  }

  const [updatedPool] = await db
    .update(pools)
    .set({
      name,
      volumeGallons: Math.round(volumeGallons),
      poolType: poolType ?? "inground",
      surfaceType: surfaceType ?? "plaster",
      sanitizerType: sanitizerType ?? "chlorine",
      locationZip: locationZip ?? null,
      locationCity: locationCity ?? null,
      locationState: locationState ?? null,
      locationLat: locationLat ?? null,
      locationLon: locationLon ?? null,
      updatedAt: new Date(),
    })
    .where(eq(pools.id, poolId))
    .returning();

  return c.json({ pool: updatedPool });
});

// DELETE /pools/:id — delete a pool and its related readings
poolRoutes.delete("/:id", requireProEntitlement, async (c) => {
  const userId = c.get("userId");
  const poolId = c.req.param("id");
  const db = createDb(c.env.DATABASE_URL);

  const [existing] = await db
    .select({ id: pools.id })
    .from(pools)
    .where(and(eq(pools.id, poolId), eq(pools.userId, userId)))
    .limit(1);

  if (!existing) {
    return c.json({ error: "Pool not found" }, 404);
  }

  await db.delete(pools).where(eq(pools.id, poolId));
  return c.body(null, 204);
});

export default poolRoutes;
