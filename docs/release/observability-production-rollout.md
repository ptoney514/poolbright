# Production Observability Rollout (`OBS_*`)

Last updated: 2026-03-02

This runbook covers issue #33: configuring observability variables for production deploy targets without committing secrets.

## Required Variables by Target

| Target | Variable | Secret | Required | Source of truth |
|---|---|---|---|---|
| iOS app | `OBS_ENABLED` | No | Yes | Xcode build settings (`PoolBright` target) |
| iOS app | `OBS_ENVIRONMENT` | No | Yes | Xcode build settings (`PoolBright` target) |
| iOS app | `OBS_POSTHOG_HOST` | No | Yes | Xcode build settings (`PoolBright` target) |
| iOS app | `OBS_POSTHOG_API_KEY` | Yes | Yes (for analytics) | CI secret store / Xcode Cloud env |
| iOS app | `OBS_SENTRY_DSN` | Yes | Yes (for error capture) | CI secret store / Xcode Cloud env |
| API (Worker) | `APP_ENV` | No | Yes | `api/wrangler.toml` `[vars]` |
| API (Worker) | `OBS_ENABLED` | No | Yes | `api/wrangler.toml` `[vars]` |
| API (Worker) | `OBS_ALERT_MIN_STATUS` | No | Optional | `api/wrangler.toml` `[vars]` |
| API (Worker) | `OBS_ALERT_WEBHOOK_URL` | Yes | Yes (for alerts) | Cloudflare secret store |
| API (Worker) | `OBS_SENTRY_DSN` | Yes | Yes (for Sentry) | Cloudflare secret store |

## iOS Configuration

`PoolBright.xcodeproj` maps these values into generated Info.plist keys:

- `OBS_ENABLED`
- `OBS_ENVIRONMENT`
- `OBS_POSTHOG_API_KEY`
- `OBS_POSTHOG_HOST`
- `OBS_SENTRY_DSN`

Use CI/build-system secret injection for secret values (do not commit keys/DSNs).

Release build example (injecting secrets at build time):

```bash
xcodebuild archive \
  -scheme PoolBright \
  -project PoolBright/PoolBright.xcodeproj \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  OBS_ENABLED=YES \
  OBS_ENVIRONMENT=production \
  OBS_POSTHOG_HOST="https://us.i.posthog.com" \
  OBS_POSTHOG_API_KEY="$OBS_POSTHOG_API_KEY" \
  OBS_SENTRY_DSN="$OBS_SENTRY_DSN"
```

## API Configuration

Non-secret production defaults are committed in `api/wrangler.toml`:

- `APP_ENV = "production"`
- `OBS_ENABLED = "true"`
- `OBS_ALERT_MIN_STATUS = "500"`

Set secrets via Wrangler:

```bash
cd api
wrangler secret put OBS_ALERT_WEBHOOK_URL
wrangler secret put OBS_SENTRY_DSN
```

## Executed Verification (2026-03-02)

- Confirmed production Worker version includes:
  - `OBS_ENABLED = true`
  - `OBS_ALERT_MIN_STATUS = 500`
  - `OBS_SENTRY_DSN` as `secret_text`
- Confirmed live production endpoint:
  - `https://poolbright-api.pernell.workers.dev/`
- Verified API request observability logs in production via `wrangler tail`.
- Verified Sentry DSN ingestion for API and iOS projects by posting test events to each Sentry Store endpoint (HTTP 200 responses).

## Post-Deploy Smoke Checklist

1. Confirm iOS app launch emits analytics event (`app_launch`) in PostHog.
2. Trigger a controlled client-side capture and confirm Sentry ingestion.
3. Trigger API 5xx (staging-safe endpoint or forced failure path) and verify:
   - Sentry event is created.
   - Alert webhook fires when status threshold is met.
4. Verify logs show `app_env=production` for app/API observability events.

## Guardrails

- Never commit `OBS_POSTHOG_API_KEY`, `OBS_SENTRY_DSN`, or webhook URLs.
- Keep all secret values in deployment secret stores only.
- Re-run this checklist after rotating observability credentials.
