#!/usr/bin/env bash
set -euo pipefail

# Small, fixed action bridge for compositor bindings. It prefers the live
# Quickshell IPC target and falls back to the installed application where a
# shell surface is unavailable. No user-provided command is evaluated.
action=${1:-}

call_shell() {
  command -v qs >/dev/null 2>&1 || return 1
  local shell_pid
  shell_pid=$(pgrep -x qs | head -n 1 || true)
  if [[ -n "$shell_pid" ]]; then
    qs ipc --pid "$shell_pid" call after-hours "$1" >/dev/null 2>&1
    return $?
  fi
  local shell_path
  shell_path=${AFTER_HOURS_QUICKSHELL_PATH:-${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/after-hours}
  [[ -e "$shell_path/shell.qml" ]] || return 1
  qs ipc -p "$shell_path" call after-hours "$1" >/dev/null 2>&1
}

case "$action" in
  launcher)
    call_shell toggleLauncher || exec hyprlauncher
    ;;
  help)
    if ! call_shell toggleHelp; then
      if command -v notify-send >/dev/null 2>&1; then
        notify-send --app-name="After Hours" "Field guide" \
          "Super+Q terminal · Super+E files · Super+Space search · Alt+Tab switch · Alt+F4 close · Super+F fullscreen · Super+Tab Atlas"
      fi
    fi
    ;;
  atlas)
    if ! call_shell toggleAtlas && command -v notify-send >/dev/null 2>&1; then
      notify-send --app-name="After Hours" "Atlas unavailable" "Start the After Hours Quickshell shell to use the workspace field."
    fi
    ;;
  terminal)
    exec kitty
    ;;
  files)
    exec dolphin
    ;;
  *)
    printf 'Usage: %s {launcher|help|atlas|terminal|files}\n' "$0" >&2
    exit 2
    ;;
esac
