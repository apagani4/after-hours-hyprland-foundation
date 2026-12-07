#!/usr/bin/env bash
set -euo pipefail

target_dir="${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland"
backup_root="${XDG_STATE_HOME:-$HOME/.local/state}/after-hours-hyprland/backups"
backup_dir="${1:-}"
if [[ -z "$backup_dir" ]]; then
  backup_dir=$(find "$backup_root" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -1 | cut -d' ' -f2-)
fi
[[ -n "${backup_dir:-}" && -d "$backup_dir" ]] || { printf 'No backup found.\n' >&2; exit 1; }
printf 'Restore %s to %s? [y/N] ' "$backup_dir" "$target_dir"
read -r answer
[[ "$answer" == y || "$answer" == Y ]] || exit 0
mkdir -p "$target_dir"
cp -a "$backup_dir/." "$target_dir/"
printf 'Restored portable configuration.\n'
