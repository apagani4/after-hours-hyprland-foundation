#!/usr/bin/env bash
set -euo pipefail

# Prepare or run a disposable Noctalia profile. Nothing is installed and no
# live configuration is written. The caller must stop conflicting shell
# instances before using --start.

usage() {
    cat <<'EOF'
Usage: noctalia-preview.sh [--start|--config-only] [--profile PATH]

  --start          launch Noctalia and keep it attached to this command
  --config-only    prepare and validate the profile, then exit (default)
  --profile PATH   use a different TOML overlay instead of the study profile
  --help           show this help

Set NOCTALIA_BIN to an approved Noctalia binary or extracted package path.
EOF
}

repo_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
mode=config-only
profile="$repo_dir/integrations/noctalia/profiles/after-hours-study.toml"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --start) mode=start; shift ;;
        --config-only) mode=config-only; shift ;;
        --profile)
            [[ $# -eq 2 ]] || { usage >&2; exit 2; }
            profile=$2
            shift 2
            ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

[[ -f "$profile" ]] || { echo "Noctalia profile not found: $profile" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "jq is required" >&2; exit 1; }

if [[ -n "${NOCTALIA_BIN:-}" ]]; then
    noctalia_bin=$NOCTALIA_BIN
else
    noctalia_bin=$(command -v noctalia || true)
fi
[[ -n "$noctalia_bin" && -x "$noctalia_bin" ]] || {
    echo "Set NOCTALIA_BIN to an approved Noctalia binary." >&2
    exit 3
}

if [[ "$mode" == start ]]; then
    if pgrep -af 'qs -n -d -p .*/components/quickshell' >/dev/null 2>&1; then
        echo "An After Hours Quickshell instance is active; stop it explicitly before --start." >&2
        exit 4
    fi
    if pgrep -x noctalia >/dev/null 2>&1; then
        echo "A Noctalia instance is already active; stop it before --start." >&2
        exit 4
    fi
fi

preview_root=$(mktemp -d "${TMPDIR:-/tmp}/after-hours-noctalia-preview.XXXXXX")
cleanup() {
    if [[ -n "${noctalia_pid:-}" ]] && kill -0 "$noctalia_pid" 2>/dev/null; then
        kill "$noctalia_pid" 2>/dev/null || true
        wait "$noctalia_pid" 2>/dev/null || true
    fi
    if [[ "${AFTER_HOURS_NOCTALIA_KEEP:-0}" != 1 ]]; then
        rm -rf -- "$preview_root"
    else
        printf 'Kept preview root: %s\n' "$preview_root" >&2
    fi
}
trap cleanup EXIT INT TERM

mkdir -p "$preview_root/config/noctalia/palettes"
AFTER_HOURS_PREFERENCES="${AFTER_HOURS_PREFERENCES:-$repo_dir/config/personal/preferences.example.json}" \
    "$repo_dir/scripts/noctalia-adapter.sh" --output "$preview_root/config/noctalia/10-after-hours.toml" >/dev/null
cp "$repo_dir/integrations/noctalia/palettes/AfterHours.json" \
    "$preview_root/config/noctalia/palettes/AfterHours.json"
cp "$profile" "$preview_root/config/noctalia/90-after-hours-profile.toml"

export NOCTALIA_CONFIG_HOME="$preview_root/config"
export NOCTALIA_STATE_HOME="$preview_root/state"
export NOCTALIA_DATA_HOME="$preview_root/data"
export NOCTALIA_CACHE_HOME="$preview_root/cache"
export XDG_CONFIG_HOME="$preview_root/config"
export XDG_STATE_HOME="$preview_root/state"
export XDG_DATA_HOME="$preview_root/data"
export XDG_CACHE_HOME="$preview_root/cache"
export XDG_DATA_DIRS="$(dirname -- "$(dirname -- "$noctalia_bin")")/share:/usr/local/share:/usr/share"

mkdir -p "$NOCTALIA_STATE_HOME" "$NOCTALIA_DATA_HOME" "$NOCTALIA_CACHE_HOME"
"$noctalia_bin" config validate "$NOCTALIA_CONFIG_HOME/noctalia"
printf 'Prepared isolated Noctalia profile.\n'
printf 'Config root: %s\n' "$preview_root/config/noctalia"
printf 'Binary: %s\n' "$noctalia_bin"

if [[ "$mode" == start ]]; then
    if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
        # Keep the foreground process attached so cleanup can terminate the
        # exact temporary instance; --daemon forks and would lose that PID.
        "$noctalia_bin" >"$preview_root/noctalia.log" 2>&1 &
        noctalia_pid=$!
        printf 'Started temporary Noctalia parent: %s\n' "$noctalia_pid"
        printf 'Press Ctrl-C to stop the temporary shell and restore your previous shell manually.\n'
        while kill -0 "$noctalia_pid" 2>/dev/null; do sleep 1; done
    else
        echo "--start requires an existing Wayland session." >&2
        exit 5
    fi
fi
