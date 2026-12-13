#!/usr/bin/env bash
# Launch only a Guide role. DesktopEntry handles executable and argument syntax.
set -euo pipefail
[[ $# == 1 ]] || exit 2
script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/desktop-roles.sh"
role=$(desktop_role_id "$1") || exit 3
entry=$(desktop_entry_path "$role") || exit 3
exec gio launch "$entry"
