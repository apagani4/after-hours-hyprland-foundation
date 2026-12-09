#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export AFTER_HOURS_ASSET_ROOT="${AFTER_HOURS_ASSET_ROOT:-$repo_root/assets}"
export AFTER_HOURS_NEXT_SCENARIO="${AFTER_HOURS_NEXT_SCENARIO:-empty}"

exec qs -n -d -p "$repo_root/prototypes/reconstruction-next/next.qml" "$@"
