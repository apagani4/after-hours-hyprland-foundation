#!/usr/bin/env bash
# Build the isolated input fixture from already staged protocol descriptions.
set -euo pipefail
umask 077
repo=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
dev=${1:-${XDG_STATE_HOME:-$HOME/.local/state}/after-hours/runtime-development/noctalia-v5.6.0}
pointer="$dev/deps/review/wlr-virtual-pointer-unstable-v1.xml"
keyboard="$dev/source/upstream/protocols/virtual-keyboard-unstable-v1.xml"
printf '%s  %s\n' \
    3ff6d540be0bc5228195bf072bde42117ea17945a5c2061add5d3cf97d6bb524 "$pointer" \
    f20c90abd1fe6cbc1837c6e957fbee64789b2992e19ada40739fe0b3cce6f5e4 "$keyboard" |
    sha256sum --check --quiet
out="$dev/build/review-input"
mkdir -p "$out"
for name in pointer keyboard; do
    wayland-scanner client-header "${!name}" "$out/$name.h"
    wayland-scanner private-code "${!name}" "$out/$name.c"
done
cc -std=c17 -Wall -Wextra -Werror -I"$out" "$repo/tests/fixtures/review-pointer.c" \
    "$out/pointer.c" "$out/keyboard.c" $(pkg-config --cflags --libs wayland-client xkbcommon) \
    -o "$out/review-input"
printf '%s\n' "$out/review-input"
