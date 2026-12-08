#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
runtime_dir=${XDG_RUNTIME_DIR:-/tmp}
config_path="$runtime_dir/after-hours-hyprpaper.conf"

case "${1:-start}" in
  start)
    command -v hyprctl >/dev/null 2>&1 || { printf 'hyprctl is required.\n' >&2; exit 1; }
    command -v jq >/dev/null 2>&1 || { printf 'jq is required to detect monitor order.\n' >&2; exit 1; }
    if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" && -d "${runtime_dir}/hypr" ]]; then
      signature=$(find "$runtime_dir/hypr" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | head -n 1)
      [[ -n "$signature" ]] && export HYPRLAND_INSTANCE_SIGNATURE="$signature"
    fi
    monitor_json=$(hyprctl monitors -j 2>/dev/null || true)
    mapfile -t monitors < <(printf '%s' "$monitor_json" | jq -r 'sort_by(.x)[] | .name' 2>/dev/null)
    [[ "${#monitors[@]}" -gt 0 ]] || { printf 'No active monitors detected.\n' >&2; exit 1; }
    preference_path="${AFTER_HOURS_PREFERENCES:-${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland/preferences.json}"
    background_set="${AFTER_HOURS_BACKGROUND_SET:-}"
    if [[ -z "$background_set" && -r "$preference_path" ]]; then
      background_set=$(jq -r '.background.set // .backgroundSet // "pigment-room"' "$preference_path")
    fi
    case "$background_set" in
      pigment-room|nocturne-field|nocturne-litho) ;;
      custom) ;;
      *) background_set=pigment-room ;;
    esac
    asset_root="${AFTER_HOURS_ASSET_ROOT:-$repo_dir/assets/backgrounds}"
    if [[ "$background_set" == "custom" ]]; then
      left_path=$(jq -r '.hardware.backgroundLeft // empty' "$preference_path" 2>/dev/null || true)
      right_path=$(jq -r '.hardware.backgroundRight // empty' "$preference_path" 2>/dev/null || true)
      [[ -n "$left_path" ]] || left_path="$asset_root/pigment-room-left.png"
      [[ -n "$right_path" ]] || right_path="$asset_root/pigment-room-right.png"
      [[ "$left_path" != *$'\n'* && "$right_path" != *$'\n'* ]] || {
        printf 'Custom background paths cannot contain newlines.\n' >&2
        exit 1
      }
    else
      # The user-facing name preserves the historical Nocturne Field
      # vocabulary, while its redistributable files use the shorter source
      # basename `nocturne-*`.
      asset_set="$background_set"
      [[ "$asset_set" == "nocturne-field" ]] && asset_set=nocturne
      left_path="$asset_root/${asset_set}-left.png"
      right_path="$asset_root/${asset_set}-right.png"
    fi
    [[ -r "$left_path" && -r "$right_path" ]] || {
      printf 'Background set is incomplete: %s\n' "$background_set" >&2
      exit 1
    }
    cat > "$config_path" <<EOF
wallpaper {
    monitor = ${monitors[0]}
    path = $left_path
    fit_mode = cover
}
EOF
    if [[ "${#monitors[@]}" -gt 1 ]]; then
      cat >> "$config_path" <<EOF
wallpaper {
    monitor = ${monitors[1]}
    path = $right_path
    fit_mode = cover
}
EOF
    else
      cat >> "$config_path" <<EOF
wallpaper {
    monitor =
    path = $left_path
    fit_mode = cover
}
EOF
    fi
    cat >> "$config_path" <<EOF
splash = false
ipc = true
EOF
    if systemctl --user is-active --quiet after-hours-hyprpaper.service; then
        hyprctl hyprpaper wallpaper "${monitors[0]},$left_path"
        if [[ "${#monitors[@]}" -gt 1 ]]; then
          hyprctl hyprpaper wallpaper "${monitors[1]},$right_path"
        fi
        printf 'Applied backgrounds to the running hyprpaper session.\n'
    elif command -v systemd-run >/dev/null 2>&1 && systemctl --user is-system-running >/dev/null 2>&1; then
        systemd-run --user --unit=after-hours-hyprpaper.service --collect --quiet hyprpaper --config "$config_path"
        printf 'Started original Nocturne Field backgrounds through the user session.\n'
    else
        nohup hyprpaper --config "$config_path" >"$runtime_dir/after-hours-hyprpaper.log" 2>&1 < /dev/null &
        printf 'Started original Nocturne Field backgrounds.\n'
    fi
    ;;
  stop)
    systemctl --user stop after-hours-hyprpaper.service 2>/dev/null || true
    pkill -x hyprpaper 2>/dev/null || true
    rm -f -- "$config_path"
    printf 'Stopped the optional wallpaper service.\n'
    ;;
  status)
    pgrep -a -x hyprpaper || true
    ;;
  *)
    printf 'Usage: %s {start|stop|status}\n' "$0" >&2
    exit 2
    ;;
esac
