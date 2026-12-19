#!/bin/sh
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ah-noctalia-cli.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT HUP INT TERM

make_runtime() {
    mkdir -p "$(dirname -- "$1")"
    cat > "$1" <<'EOF'
#!/bin/sh
exit 0
EOF
    chmod 700 "$1"
}

current="$tmp/releases/review-001/runtime/bin/noctalia"
experimental="$tmp/experimental/runtime/bin/noctalia"
official="$tmp/official/runtime/bin/noctalia"
explicit="$tmp/explicit/runtime/bin/noctalia"
environment="$tmp/environment/runtime/bin/noctalia"
path_runtime="$tmp/path/noctalia"
make_runtime "$current"
make_runtime "$experimental"
make_runtime "$official"
make_runtime "$explicit"
make_runtime "$environment"
make_runtime "$path_runtime"
ln -s releases/review-001 "$tmp/current"

mkdir -p "$tmp/state/after-hours/noctalia-foundation" \
    "$tmp/official-state/after-hours/noctalia-foundation" "$tmp/no-current"
printf '%s\nsynthetic-hash\n' "$experimental" \
    > "$tmp/state/after-hours/noctalia-foundation/runtime.experimental.path"
printf '%s\nsynthetic-hash\n' "$official" \
    > "$tmp/state/after-hours/noctalia-foundation/runtime.path"
printf '%s\nsynthetic-hash\n' "$official" \
    > "$tmp/official-state/after-hours/noctalia-foundation/runtime.path"
printf '%s\n' "$explicit" > "$tmp/explicit.path"

resolved=$(PATH=/usr/bin:/bin HOME="$tmp" XDG_DATA_HOME="$tmp" XDG_STATE_HOME="$tmp/state" \
    AFTER_HOURS_RELEASE_ROOT="$tmp" sh "$repo/scripts/noctalia-msg.sh" --resolve-binary)
[ "$resolved" = "$current" ]

resolved=$(PATH=/usr/bin:/bin HOME="$tmp" XDG_DATA_HOME="$tmp" XDG_STATE_HOME="$tmp/state" \
    AFTER_HOURS_RELEASE_ROOT="$tmp/no-current" sh "$repo/scripts/noctalia-msg.sh" --resolve-binary)
[ "$resolved" = "$experimental" ]

resolved=$(PATH=/usr/bin:/bin HOME="$tmp" XDG_DATA_HOME="$tmp/no-current" XDG_STATE_HOME="$tmp/official-state" \
    AFTER_HOURS_RELEASE_ROOT="$tmp/no-current" sh "$repo/scripts/noctalia-msg.sh" --resolve-binary)
[ "$resolved" = "$official" ]

resolved=$(PATH=/usr/bin:/bin HOME="$tmp" XDG_DATA_HOME="$tmp" XDG_STATE_HOME="$tmp/state" \
    AFTER_HOURS_RELEASE_ROOT="$tmp" AFTER_HOURS_RUNTIME_FILE="$tmp/explicit.path" \
    sh "$repo/scripts/noctalia-msg.sh" --resolve-binary)
[ "$resolved" = "$explicit" ]

resolved=$(PATH=/usr/bin:/bin HOME="$tmp" XDG_DATA_HOME="$tmp" XDG_STATE_HOME="$tmp/state" \
    AFTER_HOURS_RELEASE_ROOT="$tmp" AFTER_HOURS_RUNTIME_FILE="$tmp/explicit.path" \
    AFTER_HOURS_NOCTALIA_BIN="$environment" sh "$repo/scripts/noctalia-msg.sh" --resolve-binary)
[ "$resolved" = "$environment" ]

resolved=$(PATH="$tmp/path:/usr/bin:/bin" HOME="$tmp" XDG_DATA_HOME="$tmp/no-current" \
    XDG_STATE_HOME="$tmp/no-current" AFTER_HOURS_RELEASE_ROOT="$tmp/no-current" \
    sh "$repo/scripts/noctalia-msg.sh" --resolve-binary)
[ "$resolved" = "$path_runtime" ]

printf 'PASS explicit runtime, Current, experimental, official and PATH resolution priorities\n'
