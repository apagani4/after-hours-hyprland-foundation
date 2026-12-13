#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
mode=${1:-status}

case "$mode" in
  quickshell)
    if [[ "${AFTER_HOURS_RESUME_ONLY:-}" != 1 ]]; then
      pkill -x waybar 2>/dev/null || true
    fi
    preferences_path="${AFTER_HOURS_PREFERENCES:-${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland/preferences.json}"
    mkdir -p "$(dirname "$preferences_path")"
    if [[ ! -e "$preferences_path" ]]; then
      cp "$repo_dir/config/personal/preferences.example.json" "$preferences_path"
    fi
    # Keep the optional wallpaper helper aligned with the shell launcher. A
    # missing hyprpaper process otherwise leaves the compositor's default
    # black background while the shell itself appears healthy.
    if [[ "${AFTER_HOURS_RESUME_ONLY:-}" != 1 ]]; then
      AFTER_HOURS_PREFERENCES="$preferences_path" \
      AFTER_HOURS_ASSET_ROOT="$repo_dir/assets/backgrounds" \
        "$repo_dir/scripts/background.sh" start >/dev/null 2>&1 || true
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
    if [[ "${AFTER_HOURS_RESUME_ONLY:-}" != 1 ]]; then
      qs kill 2>/dev/null || true
      AFTER_HOURS_ASSET_ROOT="$repo_dir/assets/backgrounds" \
        "$repo_dir/scripts/background.sh" start >/dev/null 2>&1 || true
    fi
    exec waybar -c "$repo_dir/prototypes/waybar/config.jsonc" -s "$repo_dir/prototypes/waybar/style.css"
    ;;
  stop)
    # `qs kill` without selection operates on the default config. After Hours
    # is intentionally repo-backed, so select only instances whose registered
    # config path belongs to this repository. This keeps GNOME/KDE and any
    # unrelated Quickshell configuration outside the recovery action.
    if command -v jq >/dev/null 2>&1; then
      while IFS= read -r pid; do
        [[ -n "$pid" ]] || continue
        qs kill --pid "$pid" 2>/dev/null || true
      done < <(qs list --all --json 2>/dev/null | jq -r --arg config "$repo_dir/components/quickshell/shell.qml" '.[] | select(.config_path == $config) | .pid')
    fi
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
