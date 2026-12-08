#!/usr/bin/env bash
set -euo pipefail

target_dir="${XDG_CONFIG_HOME:-$HOME/.config}/after-hours-hyprland"
shell_target="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/after-hours"
desktop_target="${XDG_CONFIG_HOME:-$HOME/.config}"
backup_root="${XDG_STATE_HOME:-$HOME/.local/state}/after-hours-hyprland/backups"
backup_dir="${1:-}"
if [[ -z "$backup_dir" ]]; then
  backup_dir=$(find "$backup_root" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -1 | cut -d' ' -f2-)
fi
[[ -n "${backup_dir:-}" && -d "$backup_dir" ]] || { printf 'No backup found.\n' >&2; exit 1; }
printf 'Restore %s to %s? [y/N] ' "$backup_dir" "$target_dir"
read -r answer
[[ "$answer" == y || "$answer" == Y ]] || exit 0
if [[ -f "$backup_dir/target-absent" ]]; then
  rm -rf "$target_dir"
elif [[ -d "$backup_dir/config" ]]; then
  rm -rf "$target_dir"
  mkdir -p "$target_dir"
  cp -a "$backup_dir/config/." "$target_dir/"
else
  # Backward compatibility with backups created before the optional shell.
  mkdir -p "$target_dir"
  cp -a "$backup_dir/." "$target_dir/"
fi
if [[ -f "$backup_dir/shell-absent" ]]; then
  rm -rf "$shell_target"
elif [[ -d "$backup_dir/quickshell" ]]; then
  rm -rf "$shell_target"
  mkdir -p "$shell_target"
  cp -a "$backup_dir/quickshell/." "$shell_target/"
fi
if [[ -d "$backup_dir/desktop" ]]; then
  while IFS= read -r -d '' backup; do
    relative=${backup#"$backup_dir/desktop/"}
    target="$desktop_target/$relative"
    if [[ "$backup" == *.absent ]]; then
      target="${target%.absent}"
      rm -f "$target"
    else
      mkdir -p "$(dirname "$target")"
      cp -a "$backup" "$target"
    fi
  done < <(find "$backup_dir/desktop" -type f -print0)
fi
if [[ -d "$backup_dir/tools" ]]; then
  tool_target="${XDG_BIN_HOME:-$HOME/.local/bin}"
  while IFS= read -r -d '' backup; do
    name=${backup##*/}
    if [[ "$backup" == *.absent ]]; then
      name=${name%.absent}
      target="$tool_target/$name"
      rm -f -- "$target"
    else
      target="$tool_target/$name"
      mkdir -p "$tool_target"
      cp -a "$backup" "$target"
    fi
  done < <(find "$backup_dir/tools" -type f -print0)
fi
if [[ -d "$backup_dir/session" ]]; then
  while IFS= read -r -d '' backup; do
    relative=${backup#"$backup_dir/session/"}
    if [[ "$relative" == tools/* ]]; then
      target_relative=${relative#tools/}
      target_relative=${target_relative%.absent}
      if [[ "$backup" == *.absent ]]; then
        rm -f -- "$tool_target/$target_relative"
      else
        mkdir -p "$tool_target"
        cp -a -- "$backup" "$tool_target/$target_relative"
      fi
    elif [[ "$backup" == *.absent ]]; then
      target_relative=${relative%.absent}
      rm -f -- "$desktop_target/$target_relative"
    else
      mkdir -p "$desktop_target/$(dirname "$relative")"
      cp -a -- "$backup" "$desktop_target/$relative"
    fi
  done < <(find "$backup_dir/session" -type f -print0)
fi
printf 'Restored portable configuration.\n'
