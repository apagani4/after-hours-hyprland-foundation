#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
runtime_dir=${XDG_RUNTIME_DIR:-/tmp}
config_path="$runtime_dir/after-hours-hyprpaper.conf"

case "${1:-start}" in
  start)
    command -v hyprctl >/dev/null 2>&1 || { printf 'hyprctl is required.\n' >&2; exit 1; }
    command -v jq >/dev/null 2>&1 || { printf 'jq is required to detect monitor order.\n' >&2; exit 1; }
    mapfile -t monitors < <(hyprctl monitors -j | jq -r 'sort_by(.x)[] | .name')
    [[ "${#monitors[@]}" -gt 0 ]] || { printf 'No active monitors detected.\n' >&2; exit 1; }
    cat > "$config_path" <<EOF
wallpaper {
    monitor = ${monitors[0]}
    path = $repo_dir/assets/backgrounds/nocturne-left.png
    fit_mode = cover
}
EOF
    if [[ "${#monitors[@]}" -gt 1 ]]; then
      cat >> "$config_path" <<EOF
wallpaper {
    monitor = ${monitors[1]}
    path = $repo_dir/assets/backgrounds/nocturne-right.png
    fit_mode = cover
}
EOF
    else
      cat >> "$config_path" <<EOF
wallpaper {
    monitor =
    path = $repo_dir/assets/backgrounds/nocturne-left.png
    fit_mode = cover
}
EOF
    fi
    cat >> "$config_path" <<EOF
splash = false
ipc = true
EOF
    if systemctl --user is-active --quiet after-hours-hyprpaper.service; then
        printf 'hyprpaper is already running; use its existing instance.\n'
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
