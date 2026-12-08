#!/usr/bin/env bash
set -euo pipefail

# After Hours capture helper. It uses compositor-approved grim/slurp capture
# and never uploads or records pixels. OCR uses a temporary file in the user
# runtime directory and removes it before returning.

mode=${1:-region}
notify_result() {
  command -v notify-send >/dev/null 2>&1 || return 0
  notify-send --app-name="After Hours" "$1" "$2" >/dev/null 2>&1 || true
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || {
    notify_result "Capture unavailable" "$1 is not installed"
    exit 127
  }
}

pictures_dir=${XDG_PICTURES_DIR:-}
if [[ -z "$pictures_dir" ]] && command -v xdg-user-dir >/dev/null 2>&1; then
  pictures_dir=$(xdg-user-dir PICTURES 2>/dev/null || true)
fi
pictures_dir=${pictures_dir:-${HOME:?}/Pictures}
output_dir="$pictures_dir/Screenshots/After-Hours"

timestamp=$(date -u +%Y%m%dT%H%M%SZ)
capture_path="$output_dir/after-hours-$timestamp.png"

capture_geometry() {
  local geometry=${1:-}
  require_command grim
  [[ -n "$geometry" ]] || exit 0
  mkdir -p "$output_dir"
  grim -g "$geometry" "$capture_path"
  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy --type image/png < "$capture_path"
  fi
  notify_result "Capture saved" "$(basename "$capture_path") copied to the clipboard"
}

capture_region() {
  require_command slurp
  capture_geometry "$(slurp)"
}

capture_monitor() {
  require_command slurp
  capture_geometry "$(slurp -o)"
}

capture_window() {
  require_command hyprctl
  require_command jq
  local geometry
  geometry=$(hyprctl -j activewindow | jq -r '
    if (.at and .size and (.size[0] > 0) and (.size[1] > 0))
    then ((.at[0] | tostring) + "," + (.at[1] | tostring) + " " + (.size[0] | tostring) + "x" + (.size[1] | tostring))
    else empty end')
  [[ -n "$geometry" ]] || { notify_result "Capture cancelled" "No active window geometry was available"; exit 1; }
  capture_geometry "$geometry"
}

capture_ocr() {
  require_command grim
  require_command slurp
  require_command tesseract
  require_command wl-copy
  local runtime_dir=${XDG_RUNTIME_DIR:-/tmp}
  local temporary
  temporary=$(mktemp "$runtime_dir/after-hours-ocr.XXXXXX.png")
  trap 'rm -f -- "$temporary"' EXIT
  grim -g "$(slurp)" "$temporary"
  local languages
  languages=$(tesseract --list-langs 2>/dev/null | grep -E '^(eng|spa)$' | paste -sd+ -)
  languages=${languages:-eng}
  local text
  text=$(tesseract "$temporary" stdout -l "$languages" 2>/dev/null || true)
  if [[ -z "${text//[[:space:]]/}" ]]; then
    notify_result "OCR" "No text detected"
    exit 0
  fi
  printf '%s\n' "$text" | wl-copy --type text/plain
  notify_result "OCR copied" "Detected text is in the clipboard"
}

case "$mode" in
  region) capture_region ;;
  screen|monitor) capture_monitor ;;
  window) capture_window ;;
  ocr) capture_ocr ;;
  annotate)
    require_command grim
    require_command slurp
    temporary=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/after-hours-annotate.XXXXXX.png")
    trap 'rm -f -- "$temporary"' EXIT
    grim -g "$(slurp)" "$temporary"
    if command -v satty >/dev/null 2>&1; then
      satty --filename "$temporary"
    elif command -v swappy >/dev/null 2>&1; then
      swappy -f "$temporary"
    else
      notify_result "Annotation unavailable" "Install Satty or Swappy to annotate captures"
      exit 127
    fi
    ;;
  *)
    printf 'Usage: %s {region|window|screen|ocr|annotate}\n' "$0" >&2
    exit 2
    ;;
esac
