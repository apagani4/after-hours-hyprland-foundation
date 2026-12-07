#!/usr/bin/env bash
set -euo pipefail

dry_run=0
install_shell=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=1 ;;
    --shell) install_shell=1 ;;
    *) printf 'Usage: %s [--dry-run] [--shell]\n' "$0" >&2; exit 2 ;;
  esac
done

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
target_dir="${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland"
shell_target="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/after-hours"
backup_dir="${XDG_STATE_HOME:-$HOME/.local/state}/after-hours-hyprland/backups/$(date -u +%Y%m%dT%H%M%SZ)"
config_backup_dir="$backup_dir/config"
target_existed=0
shell_existed=0
[[ -e "$target_dir" ]] && target_existed=1
if (( install_shell )) && [[ -e "$shell_target" ]]; then shell_existed=1; fi

printf 'Target: %s\n' "$target_dir"
printf 'Backup: %s\n' "$backup_dir"
printf 'Mode: %s\n' "$([[ $dry_run -eq 1 ]] && echo simulation || echo apply)"
printf 'Shell: %s\n' "$([[ $install_shell -eq 1 ]] && echo enabled || echo skipped)"

if (( dry_run )); then exit 0; fi
mkdir -p "$backup_dir" "$target_dir"
mkdir -p "$config_backup_dir"
if (( target_existed )); then
  cp -a "$target_dir/." "$config_backup_dir/"
else
  touch "$backup_dir/target-absent"
fi
cp -a "$repo_dir/config/." "$target_dir/"
if (( install_shell )); then
  mkdir -p "$backup_dir/quickshell" "$shell_target"
  if (( shell_existed )); then
    cp -a "$shell_target/." "$backup_dir/quickshell/"
  else
    touch "$backup_dir/shell-absent"
  fi
  cp -a "$repo_dir/components/quickshell/." "$shell_target/"
fi
printf 'Installed portable configuration. The live Hyprland config was not replaced.\n'
