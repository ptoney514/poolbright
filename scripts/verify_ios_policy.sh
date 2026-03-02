#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PBXPROJ="$ROOT_DIR/PoolBright/PoolBright.xcodeproj/project.pbxproj"

if [[ ! -f "$PBXPROJ" ]]; then
  echo "[policy] Missing Xcode project file: $PBXPROJ"
  exit 1
fi

echo "[policy] Verifying iPhone-only device family"
if grep -Eq 'TARGETED_DEVICE_FAMILY = "1,2"|TARGETED_DEVICE_FAMILY = 2|TARGETED_DEVICE_FAMILY = "2"' "$PBXPROJ"; then
  echo "[policy] Found iPad device family entries. Project must stay iPhone-only."
  exit 1
fi

if ! grep -Eq 'TARGETED_DEVICE_FAMILY = "1"|TARGETED_DEVICE_FAMILY = 1' "$PBXPROJ"; then
  echo "[policy] Could not find iPhone device family settings."
  exit 1
fi

echo "[policy] Verifying portrait-only orientation for iPhone"
if ! grep -Eq 'INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = UIInterfaceOrientationPortrait;' "$PBXPROJ"; then
  echo "[policy] iPhone orientation policy must be portrait-only."
  exit 1
fi

if grep -Eq 'INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = .*Landscape' "$PBXPROJ"; then
  echo "[policy] Landscape orientations detected for iPhone."
  exit 1
fi

echo "[policy] iOS device/orientation policy checks passed."
