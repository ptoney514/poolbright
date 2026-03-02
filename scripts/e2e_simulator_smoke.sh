#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$ROOT_DIR/tmp/e2e"
DERIVED_DATA_DIR="${DERIVED_DATA_DIR:-$OUT_DIR/DerivedData}"
mkdir -p "$OUT_DIR"

resolve_sim_name() {
  local available
  available="$(xcrun simctl list devices available)"
  local preferred=("iPhone 17 Pro" "iPhone 16 Pro" "iPhone 15 Pro" "iPhone 15")
  local candidate

  for candidate in "${preferred[@]}"; do
    if printf '%s' "$available" | grep -Fq "$candidate ("; then
      echo "$candidate"
      return 0
    fi
  done

  # Fall back to the first available iPhone simulator.
  candidate="$(printf '%s\n' "$available" | sed -nE 's/^[[:space:]]+([^()]+) \(.+\) \((Booted|Shutdown)\)$/\1/p' | grep '^iPhone' | head -n 1 | sed 's/[[:space:]]*$//')"
  if [[ -z "$candidate" ]]; then
    echo "[e2e] No available iPhone simulator found."
    exit 1
  fi

  echo "$candidate"
}

SIM_NAME="${SIM_NAME:-$(resolve_sim_name)}"

echo "[e2e] Booting simulator: $SIM_NAME"
xcrun simctl boot "$SIM_NAME" >/dev/null 2>&1 || true

echo "[e2e] Building app for simulator"
xcodebuild build \
  -scheme PoolBright \
  -project "$ROOT_DIR/PoolBright/PoolBright.xcodeproj" \
  -destination "platform=iOS Simulator,name=$SIM_NAME" \
  -derivedDataPath "$DERIVED_DATA_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  >/tmp/poolbright-e2e-build.log

APP_PATH="$DERIVED_DATA_DIR/Build/Products/Debug-iphonesimulator/PoolBright.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "[e2e] Could not find built app bundle."
  exit 1
fi

echo "[e2e] Installing app: $APP_PATH"
xcrun simctl install "$SIM_NAME" "$APP_PATH"

echo "[e2e] Launching app"
LAUNCH_OUTPUT="$(xcrun simctl launch "$SIM_NAME" com.poolbright.app)"
echo "$LAUNCH_OUTPUT"

sleep 2
SHOT_PATH="$OUT_DIR/poolbright-e2e-launch.png"
echo "[e2e] Capturing screenshot: $SHOT_PATH"
xcrun simctl io "$SIM_NAME" screenshot "$SHOT_PATH" >/dev/null

if [[ ! -f "$SHOT_PATH" ]]; then
  echo "[e2e] Expected screenshot was not created."
  exit 1
fi

echo "[e2e] Verifying backend missing-env handling is explicit"
pushd "$ROOT_DIR/api" >/dev/null
npm run dev -- --local --port 8792 >/tmp/poolbright-e2e-api.log 2>&1 &
API_PID=$!
trap 'kill $API_PID >/dev/null 2>&1 || true' EXIT

echo "[e2e] Waiting for local API at 127.0.0.1:8792"
API_READY=0
for _ in {1..30}; do
  if ! kill -0 "$API_PID" >/dev/null 2>&1; then
    break
  fi
  if curl -sS --max-time 1 http://127.0.0.1:8792/ >/dev/null 2>&1; then
    API_READY=1
    break
  fi
  sleep 1
done

if [[ "$API_READY" -ne 1 ]]; then
  echo "[e2e] Local API failed to start."
  tail -n 50 /tmp/poolbright-e2e-api.log || true
  exit 1
fi

RESP="$(curl -sS -X POST http://127.0.0.1:8792/auth/signup -H 'content-type: application/json' -d '{"email":"e2e@example.com","password":"Password123!"}')"
kill $API_PID >/dev/null 2>&1 || true
trap - EXIT
popd >/dev/null

if [[ "$RESP" != *"Missing required environment bindings"* ]]; then
  echo "[e2e] Expected explicit missing-env response, got: $RESP"
  exit 1
fi

echo "[e2e] Smoke E2E complete."
