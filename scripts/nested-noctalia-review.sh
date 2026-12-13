#!/usr/bin/env bash
set -euo pipefail

# Launch the registered After Hours runtime only inside nested-review.sh.
# This helper deliberately does not call noctalia-session.sh: that command
# owns the personal compositor and its service recovery contract. The nested
# harness supplies a disposable XDG/D-Bus/Hyprland environment instead.

usage() {
    cat <<'EOF'
Usage: nested-noctalia-review.sh [RUNTIME]

Starts the supplied Noctalia 5.6.x runtime in the already-running nested
review compositor. The runtime must be an executable release build and the
plugin source is loaded from the current After Hours checkout.
EOF
}

[[ "${1:-}" != --help && "${1:-}" != -h ]] || { usage; exit 0; }
[[ "${1:-}" == "" || "$#" -eq 1 ]] || { usage >&2; exit 2; }

repo_dir=${AH_REVIEW_REPO:-}
review_root=${AH_REVIEW_RUNTIME:-}
runtime_path=${1:-${AFTER_HOURS_NOCTALIA_RUNTIME:-}}
[[ -n "$repo_dir" && -d "$repo_dir" ]] || {
    echo 'This helper must run through scripts/nested-review.sh.' >&2
    exit 5
}
[[ -n "$review_root" && -d "$review_root" ]] || {
    echo 'The nested review runtime is missing.' >&2
    exit 5
}
[[ -n "${WAYLAND_DISPLAY:-}" && -n "${HYPRLAND_IPC_DIR:-}" ]] || {
    echo 'The nested Wayland and Hyprland transports are not available.' >&2
    exit 5
}
[[ "$XDG_CONFIG_HOME" == "$review_root/config" && "$XDG_STATE_HOME" == "$review_root/state" ]] || {
    echo 'Nested Noctalia requires the disposable XDG directories from the harness.' >&2
    exit 5
}
[[ -n "$runtime_path" && -x "$runtime_path" ]] || {
    echo 'Provide a verified Noctalia runtime through AFTER_HOURS_NOCTALIA_RUNTIME or an argument.' >&2
    exit 3
}

python3 "$repo_dir/tests/fixtures/nested_session.py" --verify
version=$("$runtime_path" --version 2>/dev/null | sed -n 's/.*v\([0-9][0-9.]*\).*/\1/p' | head -n1 || true)
case "$version" in
    5.6.*) ;;
    *) echo "Unsupported nested runtime version: ${version:-unknown}" >&2; exit 3 ;;
esac

config_root="$XDG_CONFIG_HOME/noctalia"
mkdir -p "$config_root" "$config_root/palettes" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
cp -- "$repo_dir/integrations/noctalia/profiles/after-hours-observatory.toml" \
    "$config_root/90-after-hours-profile.toml"
for palette in "$repo_dir"/integrations/noctalia/palettes/*.json; do
    [[ -f "$palette" ]] || continue
    cp -- "$palette" "$config_root/palettes/$(basename -- "$palette")"
done

plugin_root="$repo_dir/integrations/noctalia/plugins"
asset_root="$repo_dir/assets/backgrounds/noctalia-creative"
overlay="$config_root/95-after-hours-nested-review.toml"
toml_quote() {
    local value=$1
    value=${value//\\/\\\\}
    value=${value//\"/\\\"}
    printf '"%s"' "$value"
}
{
    printf '# Generated only inside the disposable nested review environment.\n'
    printf '[plugins]\n'
    printf 'enabled = ["after-hours/ambient-instrument"]\n\n'
    printf '[[plugins.source]]\n'
    printf 'name = "after-hours-local"\nkind = "path"\nlocation = %s\nenabled = true\n\n' "$(toml_quote "$plugin_root")"
    printf '[plugin_settings."after-hours/ambient-instrument"]\n'
    printf 'asset_root = %s\n\n' "$(toml_quote "$asset_root")"
    printf '[shell]\noffline_mode = true\n\n'
    printf '[notification]\n'
    printf 'enable_daemon = false\n\n'
    printf '[desktop_widgets]\n'
    printf 'enabled = false\n\n'
    printf '[wallpaper]\n'
    printf 'enabled = false\n'
} > "$overlay"
chmod 600 "$overlay"

runtime_prefix=$(CDPATH= cd -- "$(dirname -- "$runtime_path")/.." && pwd)
if [[ -d "$runtime_prefix/share" ]]; then
    export XDG_DATA_DIRS="$runtime_prefix/share:/usr/local/share:/usr/share"
else
    export XDG_DATA_DIRS="/usr/local/share:/usr/share"
fi
runtime_assets="$runtime_prefix/share/noctalia/assets"
runtime_library_assets="$runtime_prefix/share/noctalia/lib/assets"
if [[ ! -d "$runtime_assets" ]]; then
    runtime_dev_root=${AFTER_HOURS_NOCTALIA_RUNTIME_DEV_ROOT:-${XDG_STATE_HOME%/state}/runtime-development/noctalia-v5.6.0}
    runtime_assets="$runtime_dev_root/source/after-hours-0007/assets"
    runtime_library_assets="$runtime_dev_root/source/after-hours-0007/lib/assets"
fi
[[ -d "$runtime_assets" ]] || { echo "Noctalia assets not found: $runtime_assets" >&2; exit 3; }
export NOCTALIA_APP_ASSETS_DIR="$runtime_assets"
if [[ -d "$runtime_library_assets" ]]; then export NOCTALIA_LIBRARY_ASSETS_DIR="$runtime_library_assets"; fi
export NOCTALIA_CONFIG_HOME="$XDG_CONFIG_HOME"
export NOCTALIA_STATE_HOME="$XDG_STATE_HOME"
export NOCTALIA_DATA_HOME="$XDG_DATA_HOME"
export NOCTALIA_CACHE_HOME="$XDG_CACHE_HOME"
export PATH="$(dirname -- "$runtime_path"):$PATH"

exec "$runtime_path"
