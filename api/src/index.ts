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
  };
  Variables: {
    userId: string;
  };
};

const app = new Hono<Env>();

// CORS for all origins (development)
app.use("*", cors());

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
  return c.json(
    { error: "Internal server error", details: err.message },
    500
  );
});

// 404 handler
app.notFound((c) => {
  return c.json({ error: "Not found" }, 404);
});

export default app;
