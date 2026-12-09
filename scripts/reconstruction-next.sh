#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export AFTER_HOURS_ASSET_ROOT="${AFTER_HOURS_ASSET_ROOT:-$repo_root/assets}"
export AFTER_HOURS_NEXT_SCENARIO="${AFTER_HOURS_NEXT_SCENARIO:-empty}"

# Keep wallpaper ownership outside the QML scene. This reuses the existing
# reversible helper and avoids loading a second full-screen image layer in
# Quickshell. Set AFTER_HOURS_NEXT_BACKGROUND=0 for a compositor-only study.
if [[ "${AFTER_HOURS_NEXT_BACKGROUND:-1}" == "1" ]]; then
  "$repo_root/scripts/background.sh" start >/dev/null 2>&1 || true
fi

exec qs -n -d -p "$repo_root/prototypes/reconstruction-next/next.qml" "$@"
