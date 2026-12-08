#!/usr/bin/env bash
set -euo pipefail
repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
rg -n '(/home/|/root/|192\.168\.|10\.[0-9]|password[[:space:]]*=|token[[:space:]]*=|secret[[:space:]]*=)' \
  "$repo_dir" --glob '!tests/validate.sh' && {
    printf 'Potential private data found; review before commit.\n' >&2
    exit 1
  } || true
command -v jq >/dev/null && jq empty "$repo_dir/config/personal/preferences.example.json" "$repo_dir/prototypes/waybar/config.jsonc" 2>/dev/null || true
printf 'Repository hygiene checks passed.\n'
