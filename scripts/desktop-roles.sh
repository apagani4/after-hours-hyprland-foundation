# Shared by the seed favorites and Guide. Keep the roles in installed
# DesktopEntry terms so pinning and launching agree across systems.
desktop_entry_path() {
    local id=$1 dir
    local -a dirs
    [[ "$id" =~ ^[A-Za-z0-9._-]+$ && "$id" != .* ]] || return 1
    IFS=: read -r -a dirs <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
    for dir in "${XDG_DATA_HOME:-$HOME/.local/share}" "${dirs[@]}"; do
        if [[ "$dir" == /* && -f "$dir/applications/$id.desktop" ]]; then
            printf '%s\n' "$dir/applications/$id.desktop"
            return
        fi
    done
    return 1
}

desktop_role_id() {
    local role=$1 mime= chosen= id
    local -a candidates
    case "$role" in
        terminal) candidates=(kitty Alacritty org.kde.konsole org.gnome.Console foot) ;;
        files) mime=inode/directory candidates=(org.kde.dolphin org.gnome.Nautilus thunar Thunar pcmanfm) ;;
        browser) mime=x-scheme-handler/https candidates=(firefox brave-browser chromium org.chromium.Chromium) ;;
        *) return 2 ;;
    esac
    if [[ -n "$mime" ]] && command -v xdg-mime >/dev/null; then
        chosen=$(XDG_CONFIG_HOME="${AFTER_HOURS_CALLER_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}}" \
            xdg-mime query default "$mime" 2>/dev/null || true)
        chosen=${chosen%.desktop}
        [[ -z "$chosen" ]] || candidates=("$chosen" "${candidates[@]}")
    fi
    for id in "${candidates[@]}"; do
        if desktop_entry_path "$id" >/dev/null; then
            printf '%s\n' "$id"
            return
        fi
    done
    return 1
}
