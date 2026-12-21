#!/usr/bin/env bash
# Launch only a Guide role. DesktopEntry handles executable and argument syntax.
set -euo pipefail
[[ $# == 1 ]] || exit 2
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

# Guide calls this helper from inside Noctalia, whose XDG_HOME roots belong to
# its isolated shell profile. Restore the caller's application environment
# before resolving or launching the DesktopEntry, and consume the bridge so
# the target application never inherits After Hours implementation variables.
restore_caller_xdg() {
    local pair target source
    for pair in \
        XDG_CONFIG_HOME:AFTER_HOURS_APP_XDG_CONFIG_HOME \
        XDG_STATE_HOME:AFTER_HOURS_APP_XDG_STATE_HOME \
        XDG_DATA_HOME:AFTER_HOURS_APP_XDG_DATA_HOME \
        XDG_CACHE_HOME:AFTER_HOURS_APP_XDG_CACHE_HOME \
        XDG_DATA_DIRS:AFTER_HOURS_APP_XDG_DATA_DIRS; do
        IFS=: read -r target source <<< "$pair"
        if [[ -v "$source" ]]; then
            export "$target=${!source}"
            unset "$source"
        fi
    done
}
restore_caller_xdg
source "$script_dir/desktop-roles.sh"
role=$(desktop_role_id "$1") || exit 3
if [[ "$1" == terminal && "${AFTER_HOURS_APP_COLORS:-0}" == 1 ]]; then
    case "$role" in
        kitty) exec python3 "$script_dir/noctalia-terminal.py" kitty ;;
        Alacritty) exec python3 "$script_dir/noctalia-terminal.py" alacritty ;;
    esac
fi
entry=$(desktop_entry_path "$role") || exit 3
exec gio launch "$entry"
