#!/usr/bin/env bash
set -euo pipefail

# Open the native Noctalia Settings window, then place that uniquely identified
# xdg-toplevel on the workspace that was active when the request began. This
# avoids Noctalia's pointer-output fallback pinning keyboard-invoked Settings
# to a different display.
command -v noctalia >/dev/null 2>&1 || { printf 'Noctalia is unavailable in this session.\n' >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { printf 'jq is required to place the Settings window.\n' >&2; exit 1; }

run_hypr() {
    local output
    output=$(hyprctl "$@" 2>&1) || { printf '%s\n' "$output" >&2; return 1; }
    printf '%s' "$output"
}

before_monitors=$(run_hypr -j monitors) || exit 1
target=$(jq -er '[.[] | select(.focused == true and .activeWorkspace.id > 0) |
    {monitor: .name, id: .activeWorkspace.id, name: .activeWorkspace.name}] | if length == 1 then .[0] else empty end' \
    <<<"$before_monitors") || { printf 'Could not identify the active output and workspace.\n' >&2; exit 1; }

noctalia msg settings-open || exit $?

deadline=$((SECONDS + 4))
clients=
while (( SECONDS < deadline )); do
    clients=$(run_hypr -j clients) || exit 1
    count=$(jq '[.[] | select(.mapped != false and
        ((.class // "") == "dev.noctalia.Noctalia" or
         (.initialClass // "") == "dev.noctalia.Noctalia"))] | length' <<<"$clients")
    [[ "$count" -gt 0 ]] && break
    sleep 0.1
done
[[ "$(jq '[.[] | select(.mapped != false and
    ((.class // "") == "dev.noctalia.Noctalia" or
     (.initialClass // "") == "dev.noctalia.Noctalia"))] | length' <<<"$clients")" == 1 ]] || {
    printf 'Could not uniquely identify the native Noctalia Settings window after opening it.\n' >&2
    exit 1
}

address=$(jq -er '[.[] | select(.mapped != false and
    ((.class // "") == "dev.noctalia.Noctalia" or
     (.initialClass // "") == "dev.noctalia.Noctalia"))][0].address' <<<"$clients")
pid=$(jq -er '[.[] | select(.mapped != false and
    ((.class // "") == "dev.noctalia.Noctalia" or
     (.initialClass // "") == "dev.noctalia.Noctalia"))][0].pid' <<<"$clients")
target_id=$(jq -er '.id' <<<"$target")
target_name=$(jq -er '.name' <<<"$target")
target_monitor=$(jq -er '.monitor' <<<"$target")
address=${address,,}
[[ "$address" =~ ^0x[0-9a-f]+$ && "$pid" =~ ^[0-9]+$ && "$target_id" =~ ^[1-9][0-9]*$ \
    && "$target_name" =~ ^[[:alnum:]_.:-]+$ && "$target_monitor" =~ ^[[:alnum:]_.-]+$ ]] || {
    printf 'The Settings placement target failed validation.\n' >&2
    exit 1
}

# Re-check the saved workspace identity before moving. If the owner changed
# workspaces during launch, preserve the current placement instead of using a
# stale target.
current_monitors=$(run_hypr -j monitors) || exit 1
still_active=$(jq --arg monitor "$target_monitor" --argjson id "$target_id" --arg name "$target_name" \
    '[.[] | select(.name == $monitor and .focused == true and .activeWorkspace.id == $id
       and .activeWorkspace.name == $name)] | length' <<<"$current_monitors")
[[ "$still_active" == 1 ]] || exit 0

expression="local w=hl.get_window(\"address:$address\"); assert(w and w.mapped and w.pid==$pid and (w.initial_class==\"dev.noctalia.Noctalia\" or w.class==\"dev.noctalia.Noctalia\"),\"Settings window changed\"); local ws=hl.get_workspace($target_id); assert(ws and ws.name==\"$target_name\",\"Target workspace changed\"); if w.workspace.id~=$target_id then hl.dispatch(hl.dsp.window.move({window=\"address:$address\",workspace=$target_id,follow=false})); end; hl.dispatch(hl.dsp.focus({window=\"address:$address\"}))"
run_hypr eval "$expression" || exit 1
