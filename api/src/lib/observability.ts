import type { Context } from "hono";

type ObservabilityBindings = {
  APP_ENV?: string;
  OBS_ENABLED?: string;
  OBS_ALERT_WEBHOOK_URL?: string;
  OBS_ALERT_MIN_STATUS?: string;
  OBS_SENTRY_DSN?: string;
};

export type RequestTrace = {
  requestId: string;
  startedAtMs: number;
  method: string;
  path: string;
  url: string;
  ip: string;
  userAgent: string;
};

type AlertPayload = {
  requestId: string;
  statusCode: number;
  method: string;
  path: string;
  durationMs: number;
  environment: string;
  userId?: string;
};

type SentryStoreConfig = {
  url: string;
};

function getEnvironment(bindings: ObservabilityBindings): string {
  return bindings.APP_ENV?.trim().toLowerCase() || "development";
}

function observabilityEnabled(bindings: ObservabilityBindings): boolean {
  const value = bindings.OBS_ENABLED?.trim().toLowerCase();
  return value !== "false" && value !== "0";
}

function shouldAlertOnStatus(bindings: ObservabilityBindings, statusCode: number): boolean {
  const configured = Number.parseInt(bindings.OBS_ALERT_MIN_STATUS ?? "", 10);
  const minStatus = Number.isFinite(configured) ? configured : 500;
  return statusCode >= minStatus;
}

function readContextUserId(c: Context): string | undefined {
  const vars = (c as unknown as { var?: Record<string, unknown> }).var;
  const value = vars?.userId;
  if (typeof value !== "string") {
    return undefined;
  }
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : undefined;
}

function buildLogEnvelope(level: "info" | "warn" | "error", event: string, payload: unknown) {
  return JSON.stringify({
    timestamp: new Date().toISOString(),
    level,
    event,
    payload,
  });
}

function logInfo(event: string, payload: unknown): void {
  console.log(buildLogEnvelope("info", event, payload));
}

function logWarn(event: string, payload: unknown): void {
  console.warn(buildLogEnvelope("warn", event, payload));
}

function logError(event: string, payload: unknown): void {
  console.error(buildLogEnvelope("error", event, payload));
}

function parseSentryDSN(dsn: string): SentryStoreConfig | null {
  let parsed: URL;
  try {
    parsed = new URL(dsn);
  } catch {
    return null;
  }

  const publicKey = parsed.username;
  const projectId = parsed.pathname.split("/").filter(Boolean).at(-1);
  if (!publicKey || !projectId) {
    return null;
  }

  const storeURL = new URL(`${parsed.protocol}//${parsed.host}/api/${projectId}/store/`);
  storeURL.searchParams.set("sentry_key", publicKey);
  storeURL.searchParams.set("sentry_version", "7");
  storeURL.searchParams.set("sentry_client", "poolbright-api-observability/1.0");

  return { url: storeURL.toString() };
}

async function postJSON(url: string, payload: unknown): Promise<Response | null> {
  try {
    const response = await fetch(url, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(payload),
    });
    return response;
  } catch {
    return null;
  }
}

async function sendSentryEvent(
  bindings: ObservabilityBindings,
  error: unknown,
  trace: RequestTrace,
  userId?: string
): Promise<void> {
  const dsn = bindings.OBS_SENTRY_DSN;
  if (!dsn) {
    return;
  }

  const sentry = parseSentryDSN(dsn);
  if (!sentry) {
    logWarn("observability.sentry.invalid_dsn", { hasDsn: true });
    return;
  }

  const errorMessage =
    error instanceof Error ? error.message : typeof error === "string" ? error : "Unknown error";
  const errorType = error instanceof Error ? error.name : "UnhandledError";
  const stack = error instanceof Error ? error.stack : undefined;
  const eventId = crypto.randomUUID().replace(/-/g, "");

  const payload = {
    event_id: eventId,
    platform: "javascript",
    level: "error",
    logger: "poolbright-api",
    environment: getEnvironment(bindings),
    message: errorMessage,
    tags: {
      request_id: trace.requestId,
      method: trace.method,
      path: trace.path,
    },
    user: userId ? { id: userId } : undefined,
    request: {
      url: trace.url,
      method: trace.method,
      headers: {
        "user-agent": trace.userAgent,
      },
      env: {
        REMOTE_ADDR: trace.ip,
      },
    },
    exception: {
      values: [
        {
          type: errorType,
          value: errorMessage,
          stacktrace: stack ? { frames: [{ filename: "worker", function: "unknown", context_line: stack }] } : undefined,
        },
      ],
    },
    extra: {
      request_id: trace.requestId,
    },
    timestamp: new Date().toISOString(),
  };

  const response = await postJSON(sentry.url, payload);
  if (!response) {
    logWarn("observability.sentry.post_failed", {
      requestId: trace.requestId,
    });
    return;
  }
  if (!response.ok) {
    logWarn("observability.sentry.non_2xx", {
      requestId: trace.requestId,
      status: response.status,
    });
  }
}

async function sendAlert(
  bindings: ObservabilityBindings,
  payload: AlertPayload
): Promise<void> {
  const webhook = bindings.OBS_ALERT_WEBHOOK_URL;
  if (!webhook || !shouldAlertOnStatus(bindings, payload.statusCode)) {
    return;
  }

  const response = await postJSON(webhook, {
    service: "poolbright-api",
    severity: "error",
    timestamp: new Date().toISOString(),
    ...payload,
  });

  if (!response) {
    logWarn("observability.alert.post_failed", {
      requestId: payload.requestId,
    });
    return;
  }

  if (!response.ok) {
    logWarn("observability.alert.non_2xx", {
      requestId: payload.requestId,
      status: response.status,
    });
  }
}

export function isProduction(bindings: ObservabilityBindings): boolean {
  return getEnvironment(bindings) === "production";
}

export function startRequestTrace<T extends { Bindings: ObservabilityBindings }>(
  c: Context<T>
): RequestTrace {
  const requestURL = new URL(c.req.url);
  const ipHeader = c.req.header("CF-Connecting-IP") ?? c.req.header("X-Forwarded-For") ?? "unknown";

  return {
    requestId: crypto.randomUUID(),
    startedAtMs: Date.now(),
    method: c.req.method,
    path: c.req.path,
    url: requestURL.toString(),
    ip: ipHeader,
    userAgent: c.req.header("User-Agent") ?? "unknown",
  };
}

export async function finalizeRequestTrace<T extends { Bindings: ObservabilityBindings }>(
  c: Context<T>,
  trace: RequestTrace,
  statusCode: number
): Promise<void> {
  const bindings = c.env;
  const durationMs = Date.now() - trace.startedAtMs;
  const userId = readContextUserId(c);
  const environment = getEnvironment(bindings);

  if (!observabilityEnabled(bindings)) {
    return;
  }

  logInfo("api.request", {
    requestId: trace.requestId,
    method: trace.method,
    path: trace.path,
    statusCode,
    durationMs,
    environment,
    userId,
  });

  if (statusCode >= 500) {
    await sendAlert(bindings, {
      requestId: trace.requestId,
      statusCode,
      method: trace.method,
      path: trace.path,
      durationMs,
      environment,
      userId,
    });
  }
}

export async function captureUnhandledError<T extends { Bindings: ObservabilityBindings }>(
  c: Context<T>,
  trace: RequestTrace,
  error: unknown
): Promise<void> {
  const bindings = c.env;
  const environment = getEnvironment(bindings);
  const userId = readContextUserId(c);
  const durationMs = Date.now() - trace.startedAtMs;

  if (!observabilityEnabled(bindings)) {
    return;
  }

  logError("api.unhandled_error", {
    requestId: trace.requestId,
    method: trace.method,
    path: trace.path,
    durationMs,
    environment,
    userId,
    error:
      error instanceof Error
        ? { name: error.name, message: error.message, stack: error.stack }
        : { message: String(error) },
  });

  await sendSentryEvent(bindings, error, trace, userId);
}
