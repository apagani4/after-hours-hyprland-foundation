#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
mode=${1:-status}

case "$mode" in
  quickshell)
    pkill -x waybar 2>/dev/null || true
    AFTER_HOURS_PREFERENCES="${AFTER_HOURS_PREFERENCES:-$repo_dir/config/personal/preferences.json}" \
      exec qs -n -d -p "$repo_dir/components/quickshell"
    ;;
  waybar)
    qs kill 2>/dev/null || true
    exec waybar -c "$repo_dir/prototypes/waybar/config.jsonc" -s "$repo_dir/prototypes/waybar/style.css"
    ;;
  stop)
    qs kill 2>/dev/null || true
    pkill -x waybar 2>/dev/null || true
    ;;
  status)
    printf 'Quickshell instances:\n'
    qs list --all 2>/dev/null || true
    printf 'Waybar processes:\n'
    pgrep -a -x waybar || true
    printf 'Optional wallpaper process:\n'
    pgrep -a -x hyprpaper || true
    ;;
  *)
    printf 'Usage: %s {quickshell|waybar|stop|status}\n' "$0" >&2
    exit 2
    ;;
esac
