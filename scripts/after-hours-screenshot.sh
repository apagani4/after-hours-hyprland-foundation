#!/bin/sh
# Prefer Noctalia's interactive region tool while it is responsive. A user
# cancelling that tool must not fall through to a second selection UI.
set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if noctalia_bin=$(sh "$script_dir/noctalia-msg.sh" --resolve-binary 2>/dev/null) &&
    "$noctalia_bin" msg status >/dev/null 2>&1; then
    # Do not chain this with `|| grim`: Escape is a normal cancellation result,
    # not a reason to open a second region selector.
    exec "$noctalia_bin" msg screenshot-region
fi

printf 'after-hours-screenshot: Noctalia is unavailable from this compositor environment; using slurp/grim without a frozen background.\n' >&2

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
