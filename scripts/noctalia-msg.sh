#!/bin/sh
# Resolve the selected After Hours Noctalia runtime without relying on the
# compositor's inherited PATH. This helper is safe to call from /bin/sh binds.
set -u

resolve_noctalia() {
    if [ -n "${AFTER_HOURS_NOCTALIA_BIN:-}" ] && [ -x "$AFTER_HOURS_NOCTALIA_BIN" ]; then
        printf '%s\n' "$AFTER_HOURS_NOCTALIA_BIN"
        return 0
    fi

    state_home=${XDG_STATE_HOME:-${HOME:?HOME must be set}/.local/state}
    runtime_root="$state_home/after-hours/noctalia-foundation"
    if [ -n "${AFTER_HOURS_RUNTIME_FILE:-}" ]; then
        runtime_files=$AFTER_HOURS_RUNTIME_FILE
    else
        runtime_files=
    fi
    if [ -n "$runtime_files" ]; then
        if [ -r "$runtime_files" ]; then
            IFS= read -r candidate < "$runtime_files" || candidate=
        else
            candidate=
        fi
        if [ -n "$candidate" ] && [ -x "$candidate" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    fi

    data_home=${XDG_DATA_HOME:-${HOME:?HOME must be set}/.local/share}
    release_root=${AFTER_HOURS_RELEASE_ROOT:-$data_home/after-hours/private-beta}
    current_link=$(readlink "$release_root/current" 2>/dev/null || true)
    case "$current_link" in
        releases/*)
            release_id=${current_link#releases/}
            case "$release_id" in
                ''|*/*|*[!A-Za-z0-9._-]*) ;;
                *)
                    candidate="$release_root/releases/$release_id/runtime/bin/noctalia"
                    if [ -x "$candidate" ]; then
                        printf '%s\n' "$candidate"
                        return 0
                    fi
                    ;;
            esac
            ;;
    esac

    if [ -z "$runtime_files" ]; then
        for runtime_file in "$runtime_root/runtime.experimental.path" "$runtime_root/runtime.path"; do
            if [ -r "$runtime_file" ]; then
                IFS= read -r candidate < "$runtime_file" || candidate=
                if [ -n "$candidate" ] && [ -x "$candidate" ]; then
                    printf '%s\n' "$candidate"
                    return 0
                fi
            fi
        done
    fi

    command_path=$(command -v noctalia 2>/dev/null || true)
    if [ -n "$command_path" ] && [ -x "$command_path" ]; then
        printf '%s\n' "$command_path"
        return 0
    fi

    return 1
}

if [ "${1:-}" = --resolve-binary ]; then
    if binary=$(resolve_noctalia); then
        printf '%s\n' "$binary"
        exit 0
    fi
    printf 'after-hours: cannot resolve a runnable Noctalia CLI. Set AFTER_HOURS_NOCTALIA_BIN or stage a release.\n' >&2
    exit 127
fi

if [ "$#" -eq 0 ]; then
    printf 'Usage: noctalia-msg.sh <Noctalia msg command> [arguments...]\n' >&2
    exit 2
fi

if ! binary=$(resolve_noctalia); then
    printf 'after-hours: cannot resolve a runnable Noctalia CLI.\n' >&2
    exit 127
fi
exec "$binary" msg "$@"
