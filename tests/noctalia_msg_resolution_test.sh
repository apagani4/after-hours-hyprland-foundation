#!/bin/sh
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ah-noctalia-cli.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/releases/review-001/runtime/bin" "$tmp/state"
cat > "$tmp/releases/review-001/runtime/bin/noctalia" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod 700 "$tmp/releases/review-001/runtime/bin/noctalia"
ln -s releases/review-001 "$tmp/current"

resolved=$(PATH=/usr/bin:/bin HOME="$tmp" XDG_DATA_HOME="$tmp" XDG_STATE_HOME="$tmp/state" \
    AFTER_HOURS_RELEASE_ROOT="$tmp" sh "$repo/scripts/noctalia-msg.sh" --resolve-binary)
[ "$resolved" = "$tmp/releases/review-001/runtime/bin/noctalia" ]

printf 'PASS staged Current resolves without relying on PATH or the personal profile\n'
