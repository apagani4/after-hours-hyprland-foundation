#!/usr/bin/env bash
# The only host transport passed to Hyprland is its parent's Wayland socket.
# Do not discover instances by sorting the user's runtime directory.
set -euo pipefail

enable_xwayland=0
negative_super_tab=0
owner_super_tab_bridge=0
wayland_debug=0
review_lang=C.UTF-8
case "${AH_REVIEW_LANG:-}" in
    ""|C.UTF-8) ;;
    es_ES.UTF-8|es_ES.utf8) review_lang="$AH_REVIEW_LANG" ;;
    *) echo 'AH_REVIEW_LANG must be C.UTF-8 or an installed es_ES UTF-8 locale.' >&2; exit 2 ;;
esac
while [[ "${1:-}" == --xwayland || "${1:-}" == --negative-super-tab ||
        "${1:-}" == --owner-super-tab-bridge || "${1:-}" == --wayland-debug ]]; do
    case "$1" in
        --xwayland) enable_xwayland=1 ;;
        --negative-super-tab) negative_super_tab=1 ;;
        --owner-super-tab-bridge) owner_super_tab_bridge=1 ;;
        --wayland-debug) wayland_debug=1 ;;
    esac
    shift
done
if [[ "$#" -lt 2 || "$1" != -- ]]; then
    echo 'Usage: nested-review.sh [--xwayland] [--negative-super-tab] [--owner-super-tab-bridge] [--wayland-debug] -- COMMAND [ARG...]' >&2
    exit 2
fi
shift
repo=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
parent=${WAYLAND_DISPLAY:?A parent Wayland transport is required}
[[ "$parent" == /* ]] || parent="${XDG_RUNTIME_DIR:?}/$parent"
[[ -S "$parent" && -O "$parent" ]] || { echo 'Invalid parent transport.' >&2; exit 5; }
umask 077
review=$(mktemp -d /tmp/ah-review.XXXXXX)
mkdir "$review"/{config,state,data,cache}
printf 'Nested review logs: %s\n' "$review"
# D-Bus activation also inherits the isolated environment. In particular do
# not inherit a session bus, DISPLAY, WAYLAND_SOCKET, PipeWire, or a HIS.
exec env -i PATH="$PATH" HOME="$HOME" LANG="$review_lang" \
    XDG_RUNTIME_DIR="$review" XDG_CONFIG_HOME="$review/config" \
    XDG_STATE_HOME="$review/state" XDG_DATA_HOME="$review/data" \
    XDG_CACHE_HOME="$review/cache" XDG_DATA_DIRS=/usr/local/share:/usr/share \
    DBUS_SYSTEM_BUS_ADDRESS="unix:path=$review/no-system-bus" \
    XDG_CURRENT_DESKTOP=Hyprland XDG_SESSION_TYPE=wayland \
    HYPRLAND_NO_RT=1 HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_VARS=1 \
    AQ_NO_MODIFIERS=1 GSETTINGS_BACKEND=memory QT_QPA_PLATFORM=wayland \
    GDK_BACKEND=wayland MOZ_ENABLE_WAYLAND=1 \
    AH_REVIEW_REPO="$repo" AH_REVIEW_RUNTIME="$review" AH_REVIEW_XWAYLAND="$enable_xwayland" \
    AH_REVIEW_NEGATIVE_SUPER_TAB="$negative_super_tab" \
    AH_REVIEW_OWNER_SUPER_TAB_BRIDGE="$owner_super_tab_bridge" \
    AH_REVIEW_WAYLAND_DEBUG="$wayland_debug" \
    PYTHONDONTWRITEBYTECODE=1 \
    dbus-run-session --config-file="$repo/tests/fixtures/review-bus.conf" -- \
    python3 "$repo/tests/fixtures/nested_session.py" "$parent" "$@"
