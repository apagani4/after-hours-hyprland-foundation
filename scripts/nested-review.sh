#!/usr/bin/env bash
set -euo pipefail

# Run a command inside a disposable nested Hyprland session. The parent
# compositor is used only as the Wayland transport for the nested output; no
# input or IPC operation is sent to the parent session.
#
# The short runtime path is deliberate: Hyprland IPC uses a UNIX socket whose
# pathname has a platform limit. Logs remain in the temporary directory until
# the caller removes that exact directory after inspection.

usage() {
    cat <<'EOF'
Usage: nested-review.sh -- COMMAND [ARG...]

Starts Hyprland 0.57.2 as a nested Wayland client with private XDG and D-Bus
state, then runs COMMAND against the child compositor. The command inherits:

  WAYLAND_DISPLAY=<discovered child socket>
  XDG_CONFIG_HOME=/tmp/ah-review.XXXXXX/config
  XDG_STATE_HOME=/tmp/ah-review.XXXXXX/state
  HYPRLAND_INSTANCE_SIGNATURE=<child signature, when available>

The parent Wayland runtime is retained only as Aquamarine transport. The
parent socket is passed only to Hyprland as an absolute transport path. Do not
point the fixture or any client at the parent socket after startup.
EOF
}

[[ "${1:-}" == -- ]] || { usage >&2; exit 2; }
shift
[[ "$#" -gt 0 ]] || { usage >&2; exit 2; }

repo_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
parent_runtime=${XDG_RUNTIME_DIR:-}
parent_wayland=${WAYLAND_DISPLAY:-}
[[ -n "$parent_runtime" && -n "$parent_wayland" ]] || {
    echo 'nested-review.sh requires an existing parent Wayland session.' >&2
    exit 5
}
parent_socket="$parent_runtime/$parent_wayland"
[[ -S "$parent_socket" ]] || {
    echo "Parent Wayland socket is not a socket: $parent_socket" >&2
    exit 5
}

review_runtime=$(mktemp -d /tmp/ah-review.XXXXXX)
chmod 700 "$review_runtime"
review_log="$review_runtime/hyprland.log"

export AH_REVIEW_REPO="$repo_dir"
export AH_REVIEW_RUNTIME="$review_runtime"
export AH_REVIEW_PARENT_SOCKET="$parent_socket"
export AH_REVIEW_WAYLAND_SOCKET="$review_runtime/wayland-1"

dbus-run-session -- bash -c '
    set -euo pipefail
    repo=$1
    runtime=$2
    parent_socket=$3
    shift 3

    # Aquamarine resolves the parent Wayland transport through
    # XDG_RUNTIME_DIR + WAYLAND_DISPLAY. Keeping that pair in the host
    # runtime is required on this host; all configuration/state and the child
    # IPC identity remain disposable and private below $runtime.
    transport_runtime=${parent_socket%/*}
    export XDG_RUNTIME_DIR="$transport_runtime"
    # Keep every session-owned state directory inside the disposable review
    # root. The parent compositor remains the only Wayland transport.
    export XDG_CONFIG_HOME="$runtime/config"
    export XDG_STATE_HOME="$runtime/state"
    export XDG_DATA_HOME="$runtime/data"
    export XDG_CACHE_HOME="$runtime/cache"
    mkdir -p "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
    # Aquamarine accepts the absolute parent socket; a bare wayland-1 would
    # make the child try to bind the parent display name instead.
    export WAYLAND_DISPLAY="$parent_socket"
    export DISPLAY=""
    export XDG_CURRENT_DESKTOP=Hyprland
    export XDG_SESSION_TYPE=wayland
    export AQ_NO_MODIFIERS=1
    export HYPRLAND_NO_RT=1
    export HYPRLAND_NO_SD_NOTIFY=1
    export HYPRLAND_NO_SD_VARS=1
    unset HYPRLAND_INSTANCE_SIGNATURE HYPRLAND_IPC_DIR

    # Invoke Hyprland directly here. The distro watchdog wrapper rewrites the
    # child Wayland environment on this host and exits before the nested
    # backend is usable; direct execution keeps the transport explicit.
    existing_wayland_sockets=$(find "$transport_runtime" -maxdepth 1 -type s -name "wayland-*" -printf "%f\\n" 2>/dev/null | sort | tr "\\n" " ")
    hyprland --config "$repo/tests/fixtures/review-hyprland.lua" \
        >"$runtime/hyprland.log" 2>&1 &
    watchdog=$!

    stop_tree() {
        local root=$1 child
        for child in $(pgrep -P "$root" 2>/dev/null || true); do
            stop_tree "$child"
        done
        kill "$root" 2>/dev/null || true
        wait "$root" 2>/dev/null || true
    }
    cleanup() {
        stop_tree "$watchdog"
    }
    trap cleanup EXIT INT TERM

    child_wayland=
    for _ in $(seq 1 100); do
        for candidate in "$transport_runtime"/wayland-*; do
            [[ -S "$candidate" ]] || continue
            candidate_name=${candidate##*/}
            [[ " $existing_wayland_sockets " == *"$candidate_name"* ]] && continue
            child_wayland=$candidate_name
            break 2
        done
        kill -0 "$watchdog" 2>/dev/null || {
            tail -n 80 "$runtime/hyprland.log" >&2 || true
            exit 1
        }
        sleep 0.1
    done
    [[ -n "$child_wayland" && -S "$transport_runtime/$child_wayland" ]] || {
        echo "Nested Wayland socket was not created below $transport_runtime" >&2
        tail -n 80 "$runtime/hyprland.log" >&2 || true
        exit 1
    }

    signature=
    for _ in $(seq 1 100); do
        signature=$(find "$transport_runtime/hypr" -mindepth 1 -maxdepth 1 -type d -printf "%f\\n" 2>/dev/null | sort | tail -n 1 || true)
        [[ -n "$signature" ]] && break
        sleep 0.1
    done
    export WAYLAND_DISPLAY="$child_wayland"
    export HYPRLAND_INSTANCE_SIGNATURE="$signature"
    export HYPRLAND_IPC_DIR="$transport_runtime/hypr/$signature"
    printf "AH_NESTED_RUNTIME=%s\\n" "$runtime"
    printf "AH_NESTED_WAYLAND=%s\\n" "$WAYLAND_DISPLAY"
    printf "AH_NESTED_SIGNATURE=%s\\n" "$HYPRLAND_INSTANCE_SIGNATURE"
    printf "AH_NESTED_EVENT_SOCKET=%s\\n" "$HYPRLAND_IPC_DIR/.socket2.sock"
    # Hyprland/Aquamarine can create the command socket lazily. Probe the
    # child compositor through a read-only query before declaring it absent.
    command_probe="$runtime/command-probe.json"
    if [[ ! -S "$HYPRLAND_IPC_DIR/.socket.sock" ]]; then
        for _ in $(seq 1 50); do
            if timeout 1 hyprctl monitors -j >"$command_probe" 2>"$runtime/command-probe.log" &&
                [[ -s "$command_probe" ]] && grep -q '"name"' "$command_probe"; then
                break
            fi
            sleep 0.1
        done
    fi
    if [[ -S "$HYPRLAND_IPC_DIR/.socket.sock" ]]; then
        printf "AH_NESTED_COMMAND_SOCKET=%s\\n" "$HYPRLAND_IPC_DIR/.socket.sock"
    else
        printf "AH_NESTED_COMMAND_SOCKET=unavailable (probe failed)\\n"
    fi

    set +e
    "$@"
    status=$?
    set -e
    exit "$status"
' _ "$repo_dir" "$review_runtime" "$parent_socket" "$@"

printf 'Nested review logs: %s\n' "$review_runtime"
