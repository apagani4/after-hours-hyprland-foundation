#!/usr/bin/env bash
set -euo pipefail

dry_run=0
install_shell=0
install_desktop=0
install_tools=0
install_session=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=1 ;;
    --shell) install_shell=1 ;;
    --desktop) install_desktop=1 ;;
    --tools) install_tools=1 ;;
    --session) install_session=1 ;;
    *) printf 'Usage: %s [--dry-run] [--shell] [--desktop] [--tools] [--session]\n' "$0" >&2; exit 2 ;;
  esac
done

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
target_dir="${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland"
shell_target="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/after-hours"
desktop_target="${XDG_CONFIG_HOME:-$HOME/.config}"
tool_target="${XDG_BIN_HOME:-$HOME/.local/bin}"
backup_dir="${XDG_STATE_HOME:-$HOME/.local/state}/after-hours-hyprland/backups/$(date -u +%Y%m%dT%H%M%SZ)"
config_backup_dir="$backup_dir/config"
desktop_backup_dir="$backup_dir/desktop"
session_backup_dir="$backup_dir/session"
target_existed=0
shell_existed=0
[[ -e "$target_dir" ]] && target_existed=1
if (( install_shell )) && [[ -e "$shell_target" ]]; then shell_existed=1; fi

printf 'Target: %s\n' "$target_dir"
printf 'Backup: %s\n' "$backup_dir"
printf 'Mode: %s\n' "$([[ $dry_run -eq 1 ]] && echo simulation || echo apply)"
printf 'Shell: %s\n' "$([[ $install_shell -eq 1 ]] && echo enabled || echo skipped)"
printf 'Desktop profiles: %s\n' "$([[ $install_desktop -eq 1 ]] && echo enabled || echo skipped)"
printf 'Everyday tools: %s\n' "$([[ $install_tools -eq 1 ]] && echo enabled || echo skipped)"
printf 'Session integration: %s\n' "$([[ $install_session -eq 1 ]] && echo enabled || echo skipped)"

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
  cp -f "$repo_dir/config/personal/preferences.example.json" "$shell_target/preferences.example.json"
  if [[ ! -e "$shell_target/preferences.json" ]]; then
    cp -f "$repo_dir/config/personal/preferences.example.json" "$shell_target/preferences.json"
  fi
  mkdir -p "$shell_target/backgrounds"
  cp -f "$repo_dir/assets/backgrounds/"*.png "$shell_target/backgrounds/"
  mkdir -p "$shell_target/scripts"
  cp -f "$repo_dir/scripts/background.sh" "$repo_dir/scripts/capture.sh" "$repo_dir/scripts/clipboard.sh" "$repo_dir/scripts/session-config.sh" "$shell_target/scripts/"
fi
if (( install_desktop )); then
  while IFS= read -r -d '' relative; do
    source="$repo_dir/config/$relative"
    target="$desktop_target/$relative"
    backup="$desktop_backup_dir/$relative"
    mkdir -p "$(dirname "$backup")" "$(dirname "$target")"
    if [[ -e "$target" ]]; then
      cp -a "$target" "$backup"
    else
      touch "$backup.absent"
    fi
    cp -a "$source" "$target"
  done < <(find "$repo_dir/config/kitty" "$repo_dir/config/swaync" "$repo_dir/config/fastfetch" -type f -print0 | sed -z "s#^$repo_dir/config/##")
fi
if (( install_tools )); then
  mkdir -p "$backup_dir/tools" "$tool_target"
  for name in capture clipboard application-profile action; do
    target="$tool_target/after-hours-$name"
    backup="$backup_dir/tools/after-hours-$name"
    if [[ -e "$target" || -L "$target" ]]; then
      cp -a "$target" "$backup"
    else
      touch "$backup.absent"
    fi
    source_name="$name.sh"
    [[ "$name" == application-profile ]] && source_name="application-profile.sh"
    [[ "$name" == action ]] && source_name="desktop-action.sh"
    cp -f "$repo_dir/scripts/$source_name" "$target"
    chmod 0755 "$target"
  done
fi
if (( install_session )); then
  mkdir -p "$session_backup_dir" "$desktop_target/hypr" "$desktop_target/systemd/user"
  for relative in hypr/hyprlock.conf hypr/hypridle.conf; do
    source="$repo_dir/config/$relative"
    target="$desktop_target/$relative"
    backup="$session_backup_dir/$relative"
    mkdir -p "$(dirname "$backup")" "$(dirname "$target")"
    if [[ -e "$target" ]]; then cp -a "$target" "$backup"; else touch "$backup.absent"; fi
    cp -a "$source" "$target"
  done
  for unit in after-hours-quickshell.service after-hours-hypridle.service; do
    source="$repo_dir/services/systemd/$unit"
    target="$desktop_target/systemd/user/$unit"
    backup="$session_backup_dir/systemd/user/$unit"
    mkdir -p "$(dirname "$backup")" "$(dirname "$target")"
    if [[ -e "$target" ]]; then cp -a "$target" "$backup"; else touch "$backup.absent"; fi
    cp -a "$source" "$target"
  done
  mkdir -p "$session_backup_dir/tools" "$tool_target"
  session_tool="$tool_target/after-hours-session"
  if [[ -e "$session_tool" || -L "$session_tool" ]]; then cp -a "$session_tool" "$session_backup_dir/tools/after-hours-session"; else touch "$session_backup_dir/tools/after-hours-session.absent"; fi
  cp -f "$repo_dir/scripts/session-config.sh" "$session_tool"
  chmod 0755 "$session_tool"
  mkdir -p "$target_dir/backgrounds"
  cp -f "$repo_dir/assets/backgrounds/"*.png "$target_dir/backgrounds/"
fi
printf 'Installed portable configuration. The live Hyprland config was not replaced.\n'
if (( install_session )); then
  printf 'Session units were installed but not enabled. Review services/systemd/README.md before enabling.\n'
fi
