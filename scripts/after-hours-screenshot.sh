#!/bin/sh
# Prefer Noctalia's interactive region tool while it is responsive. A user
# cancelling that tool must not fall through to a second selection UI.
set -u

if command -v noctalia >/dev/null 2>&1 && noctalia msg status >/dev/null 2>&1; then
    exec noctalia msg screenshot-region
fi

for tool in slurp grim wl-copy; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        printf 'after-hours-screenshot: required command not found: %s\n' "$tool" >&2
        exit 127
    fi
done

if geometry=$(slurp); then
    [ -n "$geometry" ] || exit 0
else
    result=$?
    # slurp uses 1 when the user cancels with Escape.
    [ "$result" -eq 1 ] && exit 0
    exit "$result"
fi

grim -g "$geometry" - | wl-copy
