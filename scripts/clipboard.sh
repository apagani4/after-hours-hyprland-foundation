#!/usr/bin/env bash
set -euo pipefail

# Optional local clipboard backend. It deliberately refuses to create a
# history when cliphist is absent; the shell can then explain the limitation
# instead of silently capturing user data with an ad-hoc watcher.

command -v cliphist >/dev/null 2>&1 || {
  printf 'cliphist is not installed\n' >&2
  exit 127
}

case "${1:-list}" in
  list)
    cliphist list
    ;;
  copy-index)
    index=${2:-}
    [[ "$index" =~ ^[1-9][0-9]*$ ]] || exit 2
    command -v wl-copy >/dev/null 2>&1 || exit 127
    cliphist list | sed -n "${index}p" | cliphist decode | wl-copy
    ;;
  wipe)
    cliphist wipe
    ;;
  *)
    printf 'Usage: %s {list|copy-index N|wipe}\n' "$0" >&2
    exit 2
    ;;
esac
