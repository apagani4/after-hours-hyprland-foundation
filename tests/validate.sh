#!/usr/bin/env bash
set -euo pipefail
repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
rg -n '(/home/|/root/|192\.168\.|10\.[0-9]|password[[:space:]]*=|token[[:space:]]*=|secret[[:space:]]*=)' \
  "$repo_dir" --glob '!tests/validate.sh' && {
    printf 'Potential private data found; review before commit.\n' >&2
    exit 1
  } || true
command -v jq >/dev/null && jq empty "$repo_dir/config/personal/preferences.example.json" "$repo_dir/prototypes/waybar/config.jsonc" 2>/dev/null || true

plugin_dir="$repo_dir/integrations/noctalia/plugins/ambient-instrument"
rg -q '^plugin_api = 55$' "$plugin_dir/plugin.toml"
rg -q 'key = "show_seconds"[[:space:]]*$' "$plugin_dir/plugin.toml"
rg -q 'key = "hide_when_idle"[[:space:]]*$' "$plugin_dir/plugin.toml"
rg -q 'ui\.ring' "$plugin_dir/scene.luau"
rg -q 'setWantsSecondTicks\(showSeconds\)' "$plugin_dir/scene.luau"
rg -q 'function onIpc\(event, payload\)' "$plugin_dir/theme_picker_panel.luau"
rg -q 'theme-mode-set' "$plugin_dir/theme_picker_panel.luau"
rg -q 'color-scheme-set' "$plugin_dir/theme_picker_panel.luau"

for profile in \
  "$repo_dir/integrations/noctalia/profiles/after-hours-atelier.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-observatory.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-paper.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-tidal.toml"; do
  rg -q 'after-hours/ambient-instrument:theme_picker' "$profile"
  if rg -q '(^|[ ,])"theme_picker"([ ,]|$)' "$profile"; then
    printf 'Unqualified Noctalia plugin widget in %s.\n' "$profile" >&2
    exit 1
  fi
done
printf 'Repository hygiene checks passed.\n'
