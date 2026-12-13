#!/usr/bin/env bash
set -euo pipefail

# Functional visual fixture. It is intentionally runnable only after
# nested-review.sh has established the child compositor and private XDG bus.

runtime=${1:-}
evidence=${2:-}
runtime_dev_root=${3:-}
[[ -n "${AH_REVIEW_REPO:-}" && -n "${AH_REVIEW_RUNTIME:-}" ]] || {
    echo 'This fixture must run through scripts/nested-review.sh.' >&2
    exit 5
}
[[ -x "$runtime" && -n "$evidence" && -n "$runtime_dev_root" ]] || {
    echo 'Usage: nested-spatial-review-fixture.sh RUNTIME EVIDENCE_DIR RUNTIME_DEV_ROOT' >&2
    exit 2
}

mkdir -p "$evidence"
export AFTER_HOURS_NOCTALIA_RUNTIME_DEV_ROOT="$runtime_dev_root"
noctalia_pid=
demo1=
demo2=
demo3=

cleanup() {
    kill "$noctalia_pid" "$demo1" "$demo2" "$demo3" 2>/dev/null || true
    wait "$noctalia_pid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

"$AH_REVIEW_REPO/scripts/nested-noctalia-review.sh" "$runtime" \
    >"$AH_REVIEW_RUNTIME/noctalia.log" 2>&1 &
noctalia_pid=$!
for _ in $(seq 1 80); do
    if "$runtime" msg status >/dev/null 2>&1; then break; fi
    sleep 0.25
done
"$runtime" msg status

alacritty --config-file /dev/null --class after-hours-editor \
    -T 'After Hours Editor' -e sh -c \
    'printf "AFTER HOURS EDITOR\nWorkspace 1\n"; sleep 45' \
    >"$AH_REVIEW_RUNTIME/editor.log" 2>&1 &
demo1=$!
alacritty --config-file /dev/null --class after-hours-terminal \
    -T 'After Hours Terminal' -e sh -c \
    'printf "AFTER HOURS TERMINAL\nWorkspace 1\n"; sleep 45' \
    >"$AH_REVIEW_RUNTIME/terminal.log" 2>&1 &
demo2=$!
alacritty --config-file /dev/null --class after-hours-notes \
    -T 'After Hours Notes' -e sh -c \
    'printf "AFTER HOURS NOTES\nWorkspace 2\n"; sleep 45' \
    >"$AH_REVIEW_RUNTIME/notes.log" 2>&1 &
demo3=$!
sleep 2

hyprctl -j monitors >"$evidence/00-monitors.json"
hyprctl -j workspaces >"$evidence/00-workspaces.json"
hyprctl -j clients >"$evidence/00-clients.json"
grim "$evidence/01-desktop-with-synthetic-windows.png"

"$runtime" msg panel-toggle 'after-hours/ambient-instrument:spatial_overview'
sleep 2
grim "$evidence/02-spatial-overview.png"

"$runtime" msg panel-toggle 'after-hours/ambient-instrument:guide_panel'
sleep 1
grim "$evidence/03-guide.png"
"$runtime" msg panel-toggle 'after-hours/ambient-instrument:guide_panel'
sleep 1

"$runtime" msg panel-toggle 'after-hours/ambient-instrument:theme_picker_panel'
sleep 1
grim "$evidence/04-studio.png"
"$runtime" msg panel-toggle 'after-hours/ambient-instrument:theme_picker_panel'
sleep 1

hyprctl -j clients >"$evidence/05-clients-after.png"
address=$(jq -r '.[] | select(.class == "after-hours-terminal") | .address' "$evidence/00-clients.json")
[[ "$address" =~ ^0x[0-9a-f]+$ ]] || { echo 'Synthetic window identity was not unambiguous.' >&2; exit 1; }
focus_expression="hl.dsp.focus({ window = \"address:$address\" })"
focus_result=$(hyprctl dispatch "$focus_expression" 2>&1) || {
    echo "Nested focus dispatch failed for verified identity $address: $focus_result" >&2
    exit 1
}
sleep 0.5
hyprctl -j activewindow >"$evidence/06-activewindow.json"
jq -e --arg address "$address" '.address == $address and (.class | startswith("after-hours-"))' \
    "$evidence/06-activewindow.json" >/dev/null || {
    echo 'Nested focus identity did not settle on the synthetic client.' >&2
    cat "$evidence/06-activewindow.json" >&2
    exit 1
}
hyprctl dispatch 'hl.dsp.focus({ workspace = "2" })' >/dev/null
hyprctl -j monitors >"$evidence/07-monitor-workspace-2.json"
hyprctl dispatch 'hl.dsp.focus({ workspace = "1" })' >/dev/null
hyprctl dispatch "hl.dsp.window.close({ window = \"address:$address\" })" >/dev/null
sleep 1
hyprctl -j clients >"$evidence/08-clients-after-identity-close.json"
jq -e --arg address "$address" 'all(.[]; .address != $address)' \
    "$evidence/08-clients-after-identity-close.json" >/dev/null
cp -- "$AH_REVIEW_RUNTIME/noctalia.log" "$evidence/noctalia.log"
printf 'Fixture evidence written to %s\n' "$evidence"
