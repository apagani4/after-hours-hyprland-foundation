#!/usr/bin/env bash
set -euo pipefail

dry_run=0
if [[ "${1:-}" == "--dry-run" ]]; then dry_run=1; fi
if [[ "${1:-}" != "" && "${1:-}" != "--dry-run" ]]; then
  printf 'Usage: %s [--dry-run]\n' "$0" >&2
  exit 2
fi

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
target_dir="${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland"
backup_dir="${XDG_STATE_HOME:-$HOME/.local/state}/after-hours-hyprland/backups/$(date -u +%Y%m%dT%H%M%SZ)"

printf 'Target: %s\n' "$target_dir"
printf 'Backup: %s\n' "$backup_dir"
printf 'Mode: %s\n' "$([[ $dry_run -eq 1 ]] && echo simulation || echo apply)"

if (( dry_run )); then exit 0; fi
mkdir -p "$backup_dir" "$target_dir"
if [[ -e "$target_dir" ]]; then cp -a "$target_dir/." "$backup_dir/"; fi
cp -a "$repo_dir/config/." "$target_dir/"
printf 'Installed portable configuration. The live Hyprland config was not replaced.\n'
