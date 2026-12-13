#!/usr/bin/env bash
# Launch only a Guide role. DesktopEntry handles executable and argument syntax.
set -euo pipefail
[[ $# == 1 ]] || exit 2
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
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
