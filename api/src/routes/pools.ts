import { Hono } from "hono";
import { eq } from "drizzle-orm";
import { createDb } from "../db";
import { pools } from "../db/schema";

type Env = {
  Bindings: {
    JWT_SECRET: string;
    DATABASE_URL: string;
  };
  Variables: {
    userId: string;
  };
};

const poolRoutes = new Hono<Env>();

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
poolRoutes.post("/", async (c) => {
  const userId = c.get("userId");
  const body = await c.req.json<{
    name: string;
    volumeGallons: number;
    poolType?: string;
    surfaceType?: string;
    sanitizerType?: string;
    locationZip?: string;
    locationCity?: string;
    locationState?: string;
    locationLat?: number;
    locationLon?: number;
  }>();

  if (!body.name || !body.volumeGallons) {
    return c.json({ error: "name and volumeGallons are required" }, 400);
  }

  const db = createDb(c.env.DATABASE_URL);

  const [pool] = await db
    .insert(pools)
    .values({
      userId,
      name: body.name,
      volumeGallons: body.volumeGallons,
      poolType: body.poolType ?? "inground",
      surfaceType: body.surfaceType ?? "plaster",
      sanitizerType: body.sanitizerType ?? "chlorine",
      locationZip: body.locationZip ?? null,
      locationCity: body.locationCity ?? null,
      locationState: body.locationState ?? null,
      locationLat: body.locationLat ?? null,
      locationLon: body.locationLon ?? null,
    })
    .returning();

  return c.json({ pool }, 201);
});

export default poolRoutes;
