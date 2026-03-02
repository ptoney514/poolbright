import { Hono } from "hono";
import { cors } from "hono/cors";
import { authMiddleware } from "./middleware/auth";
import {
  captureUnhandledError,
  finalizeRequestTrace,
  isProduction,
  startRequestTrace,
  type RequestTrace,
} from "./lib/observability";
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
    OBS_ENABLED?: string;
    OBS_ALERT_WEBHOOK_URL?: string;
    OBS_ALERT_MIN_STATUS?: string;
    OBS_SENTRY_DSN?: string;
  };
  Variables: {
    userId: string;
    tokenJti: string;
    tokenExpiresAt: number;
    requestId: string;
    requestStartedAtMs: number;
  };
};

const app = new Hono<Env>();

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

function missingCoreBindings(bindings: Env["Bindings"]): string[] {
  const missing: string[] = [];
  if (!bindings.DATABASE_URL || bindings.DATABASE_URL.trim().length === 0) {
    missing.push("DATABASE_URL");
  }
  if (!bindings.JWT_SECRET || bindings.JWT_SECRET.trim().length === 0) {
    missing.push("JWT_SECRET");
  }
  return missing;
}

app.use(
  "*",
  cors({
    origin: (origin, c) => resolveCorsOrigin(origin, c.env),
    allowMethods: ["GET", "HEAD", "PUT", "POST", "PATCH", "DELETE", "OPTIONS"],
    allowHeaders: ["Content-Type", "Authorization"],
  })
);

app.use("*", async (c, next) => {
  const trace = startRequestTrace(c);
  c.set("requestId", trace.requestId);
  c.set("requestStartedAtMs", trace.startedAtMs);
  c.header("X-Request-ID", trace.requestId);

  let statusCode = 500;
  try {
    await next();
    statusCode = c.res.status;
  } finally {
    await finalizeRequestTrace(c, trace, statusCode);
  }
});

app.use("*", async (c, next) => {
  if (c.req.path === "/") {
    await next();
    return;
  }

  const missing = missingCoreBindings(c.env);
  if (missing.length > 0) {
    return c.json(
      {
        error: "Missing required environment bindings",
        missing,
        requestId: readStringVariable(c, "requestId"),
      },
      503
    );
  }

  await next();
});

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

function readStringVariable(c: { var?: Record<string, unknown> }, key: string): string | undefined {
  const value = c.var?.[key];
  if (typeof value !== "string") {
    return undefined;
  }
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : undefined;
}

function readNumberVariable(c: { var?: Record<string, unknown> }, key: string): number | undefined {
  const value = c.var?.[key];
  if (typeof value === "number" && Number.isFinite(value)) {
    return value;
  }
  return undefined;
}

function buildTraceFromContext(c: { req: { method: string; path: string; url: string; header: (name: string) => string | undefined }; var?: Record<string, unknown> }): RequestTrace {
  return {
    requestId: readStringVariable(c, "requestId") ?? crypto.randomUUID(),
    startedAtMs: readNumberVariable(c, "requestStartedAtMs") ?? Date.now(),
    method: c.req.method,
    path: c.req.path,
    url: c.req.url,
    ip: c.req.header("CF-Connecting-IP") ?? c.req.header("X-Forwarded-For") ?? "unknown",
    userAgent: c.req.header("User-Agent") ?? "unknown",
  };
}

// Global error handler
app.onError(async (err, c) => {
  const trace = buildTraceFromContext(c);
  await captureUnhandledError(c, trace, err);
  c.header("X-Request-ID", trace.requestId);

  if (isProduction(c.env)) {
    return c.json({ error: "Internal server error", requestId: trace.requestId }, 500);
  }
  const details = err instanceof Error ? err.message : String(err);
  return c.json(
    { error: "Internal server error", requestId: trace.requestId, details },
    500
  );
});

// 404 handler
app.notFound((c) => {
  const requestId = readStringVariable(c, "requestId");
  if (requestId) {
    c.header("X-Request-ID", requestId);
  }
  return c.json({ error: "Not found", requestId }, 404);
});

export default app;
