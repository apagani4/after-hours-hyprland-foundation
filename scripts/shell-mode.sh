#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
mode=${1:-status}

case "$mode" in
  quickshell)
    pkill -x waybar 2>/dev/null || true
    preferences_path="${AFTER_HOURS_PREFERENCES:-${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland/preferences.json}"
    mkdir -p "$(dirname "$preferences_path")"
    if [[ ! -e "$preferences_path" ]]; then
      cp "$repo_dir/config/personal/preferences.example.json" "$preferences_path"
    fi
    AFTER_HOURS_PREFERENCES="$preferences_path" \
    AFTER_HOURS_ASSET_ROOT="$repo_dir/assets/backgrounds" \
    AFTER_HOURS_BACKGROUND_SCRIPT="$repo_dir/scripts/background.sh" \
    AFTER_HOURS_CAPTURE_SCRIPT="$repo_dir/scripts/capture.sh" \
    AFTER_HOURS_CLIPBOARD_SCRIPT="$repo_dir/scripts/clipboard.sh" \
    AFTER_HOURS_SESSION_SCRIPT="$repo_dir/scripts/session-config.sh" \
    AFTER_HOURS_APPLICATION_PROFILE_SCRIPT="$repo_dir/scripts/application-profile.sh" \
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
    printf 'Hypridle process:\n'
    pgrep -a -x hypridle || true
    ;;
  *)
    printf 'Usage: %s {quickshell|waybar|stop|status}\n' "$0" >&2
    exit 2
    ;;
esac
