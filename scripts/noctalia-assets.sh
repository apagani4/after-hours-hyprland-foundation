# Sourced by the launcher and the minimal isolated runtime probe.
# Meson builds use their own source tree. Installed binaries ship both
# bundles under share/noctalia/assets.
resolve_noctalia_assets() {
    local binary=$1 bin_dir manifest source
    bin_dir=$(dirname -- "$(realpath -e -- "$binary")") || return 1
    manifest="$bin_dir/meson-info/meson-info.json"
    if [[ -r "$manifest" ]]; then
        source=$(jq -er --arg build "$bin_dir" \
            'select(.directories.build == $build) | .directories.source' "$manifest") || return 1
        runtime_assets_dir="$source/assets"
        runtime_library_assets_dir="$source/lib/assets"
    else
        runtime_assets_dir="$(dirname -- "$bin_dir")/share/noctalia/assets"
        runtime_library_assets_dir="$runtime_assets_dir"
    fi
    if [[ ! -s "$runtime_assets_dir/translations/en.json" ||
          ! -s "$runtime_library_assets_dir/fonts/noctalia-tabler.ttf" ||
          ! -s "$runtime_library_assets_dir/fonts/tabler.json" ]]; then
        printf 'Missing application or UI assets for %s.\n' "$binary" >&2
        return 1
    fi
}
