import { Hono } from "hono";
import { cors } from "hono/cors";
import { authMiddleware } from "./middleware/auth";
import authRoutes from "./routes/auth";
import poolRoutes from "./routes/pools";
import readingRoutes from "./routes/readings";

type Env = {
  Bindings: {
    JWT_SECRET: string;
    DATABASE_URL: string;
    RESEND_API_KEY: string;
    RESEND_FROM_EMAIL: string;
    RESET_PASSWORD_URL_BASE: string;
    APPLE_SHARED_SECRET?: string;
    APPLE_BUNDLE_ID?: string;
    APP_ENV?: string;
    CORS_ALLOWED_ORIGINS?: string;
  };
  Variables: {
    userId: string;
    tokenJti: string;
    tokenExpiresAt: number;
  };
};

const app = new Hono<Env>();

function isProduction(bindings: Env["Bindings"]): boolean {
  return bindings.APP_ENV?.toLowerCase() === "production";
}

function parseAllowedOrigins(value?: string): Set<string> {
  if (!value) {
    return new Set();
  }

  const origins = value
    .split(",")
    .map((origin) => origin.trim())
    .filter((origin) => origin.length > 0);

  return new Set(origins);
}

function resolveCorsOrigin(origin: string, bindings: Env["Bindings"]): string | null {
  if (!origin) {
    return null;
  }

  const allowedOrigins = parseAllowedOrigins(bindings.CORS_ALLOWED_ORIGINS);
  if (allowedOrigins.has(origin)) {
    return origin;
  }

  if (!isProduction(bindings)) {
    const devOriginPrefixes = ["http://localhost:", "http://127.0.0.1:", "http://[::1]:"];
    if (devOriginPrefixes.some((prefix) => origin.startsWith(prefix))) {
      return origin;
    }
  }

  return null;
}

app.use(
  "*",
  cors({
    origin: (origin, c) => resolveCorsOrigin(origin, c.env),
    allowMethods: ["GET", "HEAD", "PUT", "POST", "PATCH", "DELETE", "OPTIONS"],
    allowHeaders: ["Content-Type", "Authorization"],
  })
);

// Health check
app.get("/", (c) => {
  return c.json({ status: "ok", service: "poolbright-api" });
});

// Auth routes (no auth middleware)
app.route("/auth", authRoutes);

// Protected routes
app.use("/pools/*", authMiddleware);
app.use("/readings/*", authMiddleware);
app.route("/pools", poolRoutes);
app.route("/", readingRoutes);

// Global error handler
app.onError((err, c) => {
  console.error("Unhandled error:", err);
  if (isProduction(c.env)) {
    return c.json({ error: "Internal server error" }, 500);
  }
  return c.json({ error: "Internal server error", details: err.message }, 500);
});

// 404 handler
app.notFound((c) => {
  return c.json({ error: "Not found" }, 404);
});

export default app;
