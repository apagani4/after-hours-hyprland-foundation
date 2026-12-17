#!/usr/bin/env bash
set -euo pipefail

# Small, fixed action bridge for compositor bindings. It prefers the live
# Quickshell IPC target and falls back to the installed application where a
# shell surface is unavailable. No user-provided command is evaluated.
action=${1:-}

case "$action" in
  launcher)
    exec noctalia msg panel-toggle launcher
    ;;
  help)
    exec noctalia msg panel-toggle after-hours/ambient-instrument:guide_panel
    ;;
  atlas)
    exec noctalia msg panel-toggle after-hours/ambient-instrument:spatial_overview
    ;;
  overview)
    exec noctalia msg panel-toggle after-hours/ambient-instrument:spatial_overview
    ;;
  settings)
    if [[ -n "${AFTER_HOURS_SETTINGS_OPEN:-}" && -x "$AFTER_HOURS_SETTINGS_OPEN" ]]; then
      exec "$AFTER_HOURS_SETTINGS_OPEN"
    fi
    exec noctalia msg settings-open
    ;;
  terminal)
    exec kitty
    ;;
  files)
    exec dolphin
    ;;
  *)
    printf 'Usage: %s {launcher|help|overview|settings|terminal|files}\n' "$0" >&2
    exit 2
    ;;
esac
