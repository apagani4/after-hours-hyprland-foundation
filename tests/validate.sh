#!/usr/bin/env bash
set -euo pipefail
repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
if rg -n -P '(/home/|/root/|192\.168\.|10\.[0-9]{1,3}(?:\.[0-9]{1,3}){2}|password[[:space:]]*=|token[[:space:]]*=|secret[[:space:]]*=)' \
  "$repo_dir" --glob '!tests/validate.sh'; then
    printf 'Potential private data found; review before commit.\n' >&2
    exit 1
fi
command -v jq >/dev/null && jq empty "$repo_dir/config/personal/preferences.example.json" "$repo_dir/prototypes/waybar/config.jsonc" 2>/dev/null || true

plugin_dir="$repo_dir/integrations/noctalia/plugins/ambient-instrument"
atlas_dir="$repo_dir/integrations/noctalia/plugins/system-atlas"
rg -q '^plugin_api = 55$' "$plugin_dir/plugin.toml"
rg -q '^version = "0\.12\.0"$' "$plugin_dir/plugin.toml"
rg -q 'key = "show_seconds"[[:space:]]*$' "$plugin_dir/plugin.toml"
rg -q 'key = "hide_when_idle"[[:space:]]*$' "$plugin_dir/plugin.toml"
rg -q 'key = "background"[[:space:]]*$' "$plugin_dir/plugin.toml"
rg -q 'ui\.progress' "$plugin_dir/scene.luau"
rg -q 'setUpdateInterval' "$plugin_dir/scene.luau"
rg -q '^version = "0\.4\.0"$' "$atlas_dir/plugin.toml"
rg -q 'local function detailRow' "$atlas_dir/atlas.luau"
rg -q 'detailRow\("thermometer"' "$atlas_dir/atlas.luau"
rg -q 'detailRow\("database"' "$atlas_dir/atlas.luau"
rg -q 'detailRow\("arrows-down-up"' "$atlas_dir/atlas.luau"
rg -q 'noctalia\.tr\("atlas\.live"\)' "$atlas_dir/atlas.luau"
! rg -q 'table\.concat\(details' "$atlas_dir/atlas.luau"
rg -q 'setWantsSecondTicks\(showSeconds and not showMedia\)' "$plugin_dir/scene.luau"
rg -q 'getConfig\("background"\)' "$plugin_dir/scene.luau"
rg -q 'function onIpc\(event, _payload\)' "$plugin_dir/theme_picker_panel.luau"
rg -q 'local function paletteId' "$plugin_dir/theme_picker_panel.luau"
rg -q "local function settingRow" "$plugin_dir/theme_picker_panel.luau"
rg -q 'config-set' "$plugin_dir/theme_picker_panel.luau"
rg -q 'theme-mode-set' "$plugin_dir/theme_picker_panel.luau"
rg -q 'color-scheme-set' "$plugin_dir/theme_picker_panel.luau"
rg -q 'noctalia\.tr\("studio\.tooltip"\)' "$plugin_dir/theme_picker.luau"
rg -q 'return noctalia\.tr\("overview\." \.\. key\)' "$plugin_dir/spatial_overview.luau"
rg -q 'tooltip = tr\("close_controls"\)' "$plugin_dir/media_ribbon.luau"
rg -q 'statusLabel' "$plugin_dir/media-model.luau"
python3 -m json.tool "$plugin_dir/translations/en.json" >/dev/null
python3 -m json.tool "$plugin_dir/translations/es.json" >/dev/null
python3 -m json.tool "$repo_dir/integrations/noctalia/palettes/Dusk.json" >/dev/null
rg -q '^id = "guide"$' "$plugin_dir/plugin.toml"
rg -q '^entry = "guide\.luau"$' "$plugin_dir/plugin.toml"
rg -q '^id = "spatial_overview"$' "$plugin_dir/plugin.toml"
rg -q '^entry = "spatial_overview\.luau"$' "$plugin_dir/plugin.toml"
rg -q '^key = "overview_layout"$' "$plugin_dir/plugin.toml"
rg -q '"9", "0"' "$plugin_dir/plugin.toml"
rg -q 'ui\.dragSource' "$plugin_dir/spatial_overview.luau"
rg -q 'ui\.dropZone' "$plugin_dir/spatial_overview.luau"
! rg -q 'ui\.scroll' "$plugin_dir/spatial_overview.luau"
rg -q 'quick_switcher = "layout_quick_switcher"' "$plugin_dir/spatial_overview.luau"
rg -q 'desktop_strip = "layout_desktop_strip"' "$plugin_dir/spatial_overview.luau"
rg -q 'default = "quick_switcher"' "$plugin_dir/plugin.toml"
rg -q 'journalApplied\(record\)' "$plugin_dir/theme_picker_panel.luau"
rg -q '^id = "guide_panel"$' "$plugin_dir/plugin.toml"
rg -q '^id = "desktop_tools_panel"$' "$plugin_dir/plugin.toml"
! rg -q 'after-hours-action|atlas unavaliable|quickshell shell' "$repo_dir/config/hypr/hyprland.lua"
! rg -q 'DP-1|DP-3' "$repo_dir/config/hypr/hyprland.lua" "$repo_dir/config/hypr/game-workspace.lua"
rg -q 'hl.bind\("SUPER \+ SPACE", hl.dsp.exec_cmd\("hyprlauncher"\)\)' "$repo_dir/config/hypr/hyprland.lua"
test -s "$plugin_dir/guide.luau"
test -s "$plugin_dir/guide_panel.luau"
test -s "$plugin_dir/desktop_compositions.luau"
test -s "$plugin_dir/desktop_tools.luau"
test -s "$plugin_dir/desktop_tools_panel.luau"
rg -q 'desktop_widgets\.widget_order' "$plugin_dir/desktop_compositions.luau"
rg -q 'config-set' "$plugin_dir/desktop_compositions.luau"
rg -q 'local function safePath' "$plugin_dir/desktop_compositions.luau"
rg -q 'desktop-composition-transaction.json' "$plugin_dir/desktop_compositions.luau"
rg -q 'affected_one' "$plugin_dir/translations/en.json"
rg -q 'desktop-widgets-edit' "$plugin_dir/desktop_compositions.luau"
rg -q 'desktop_compositions' "$plugin_dir/desktop_tools_panel.luau"
test -s "$plugin_dir/spatial_overview.luau"
test -s "$plugin_dir/workspace-model.luau"
if command -v lua >/dev/null; then
  (cd "$repo_dir" && lua tests/workspace-model.lua)
fi
python3 "$repo_dir/tests/beta-selection-guard.py"
python3 "$repo_dir/tests/beta-recovery-message-test.py"
python3 "$repo_dir/tests/beta-xdg-doctor-test.py"
python3 "$repo_dir/tests/beta-backup-test.py"
python3 "$repo_dir/tests/compositor-preferences-unit.py"
! rg -q '"focuswindow"|"closewindow"' "$plugin_dir/spatial_overview.luau" "$plugin_dir/guide_panel.luau"
rg -q 'guide\.' "$plugin_dir/guide_panel.luau"
rg -q 'settings-open' "$plugin_dir/guide_panel.luau"
rg -q 'panelRoute\("launcher"\)' "$plugin_dir/guide_panel.luau"
rg -q 'workspace-switch.*next' "$plugin_dir/guide_panel.luau"
rg -q 'spatial_overview' "$plugin_dir/guide_panel.luau"
! rg -q 'view-grid' "$plugin_dir/guide_panel.luau"
rg -F -q 'ipc("window-switcher")' "$plugin_dir/guide_panel.luau"
if rg -F -q '"window-switcher", "open"' "$plugin_dir/guide_panel.luau"; then
  printf 'Field guide uses the unsupported window-switcher open argument.\n' >&2
  exit 1
fi
if rg -q 'glyph = "(utilities-terminal|system-file-manager|web-browser|go-previous|go-next|window-close|audio-volume-high|notifications|edit-paste)"' "$plugin_dir/guide_panel.luau"; then
  printf 'Field guide contains unverified Noctalia glyph names.\n' >&2
  exit 1
fi
if rg -q 'os\.execute|io\.popen|loadstring' "$plugin_dir/guide_panel.luau"; then
  printf 'Field guide contains an unreviewed dynamic execution path.\n' >&2
  exit 1
fi

for profile in \
  "$repo_dir/integrations/noctalia/profiles/after-hours-atelier.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-observatory.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-paper.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-tidal.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-viaduct.toml" \
  "$repo_dir/integrations/noctalia/profiles/after-hours-dusk.toml"; do
  rg -q 'after-hours/ambient-instrument:theme_picker' "$profile"
  rg -q 'after-hours/ambient-instrument:guide' "$profile"
  rg -q '^type = "audio"$' "$profile"
  rg -q '^type = "media"$' "$profile"
  rg -F -q 'type = "after-hours/ambient-instrument:desktop_tools"' "$profile"
  if rg -q '(^|[ ,])"theme_picker"([ ,]|$)' "$profile"; then
    printf 'Unqualified Noctalia plugin widget in %s.\n' "$profile" >&2
    exit 1
  fi
done

python3 - "$repo_dir" <<'PY'
from pathlib import Path
import ast
import json, re, sys, tomllib
root = Path(sys.argv[1])
ast.parse((root / "tests/fixtures/native_composition_completion_review.py").read_text())
ast.parse((root / "tests/fixtures/overview_layout_review.py").read_text())
ast.parse((root / "tests/fixtures/session_recovery_review.py").read_text())
ast.parse((root / "tests/fixtures/studio_grid_review.py").read_text())
ast.parse((root / "tests/fixtures/widget_catalog_review.py").read_text())
expected = ["wifi", "bluetooth", "notification", "audio", "media",
            "after-hours/ambient-instrument:desktop_tools"]
for name in ("atelier", "observatory", "paper", "tidal", "viaduct", "dusk"):
    path = root / "integrations/noctalia/profiles" / f"after-hours-{name}.toml"
    with path.open("rb") as stream:
        profile = tomllib.load(stream)
    actual = [item["type"] for item in profile["control_center"]["shortcuts"]]
    if actual != expected or len(actual) > 6:
        raise SystemExit(f"Invalid Control Center shortcut set in {path.name}: {actual}")
plugin = tomllib.loads((root / "integrations/noctalia/plugins/ambient-instrument/plugin.toml").read_text())
entries = {item["id"]: item for item in plugin.get("panel", [])}
if entries.get("desktop_compositions", {}).get("entry") != "desktop_compositions.luau":
    raise SystemExit("Desktop composition panel is not registered")
if not any(item.get("id") == "desktop_tools" for item in plugin.get("shortcut", [])):
    raise SystemExit("After Hours Control Center shortcut is not registered")
for name in ("dusk", "paper", "viaduct"):
    profile = tomllib.loads((root / "integrations/noctalia/profiles" / f"after-hours-{name}.toml").read_text())
    bar = profile["bar"][name]
    groups = {item["id"]: item for item in bar["capsule_group"]}
    if bar.get("capsule") is not False or bar.get("center") != ["group:time_media"]:
        raise SystemExit(f"{name} bar still has implicit capsules or separate clock/media groups")
    if groups.get("time_media", {}).get("members") != ["clock", "media"]:
        raise SystemExit(f"{name} bar does not group clock and media as one information lane")
    if set(groups) != {"navigation", "system", "time_media"}:
        raise SystemExit(f"Unexpected {name} functional capsule groups: {sorted(groups)}")
    if any("capsule_thickness" in group for group in groups.values()):
        raise SystemExit(f"{name} uses capsule_thickness inside groups instead of the native bar-level key")
paper_bar = tomllib.loads((root / "integrations/noctalia/profiles/after-hours-paper.toml").read_text())["bar"]["paper"]
if paper_bar.get("background_opacity") != 0.0 or paper_bar.get("compositor_blur") is not False \
        or paper_bar.get("shadow") is not False:
    raise SystemExit("Paper bar background still duplicates the three functional capsule surfaces")
overview_source = (root / "integrations/noctalia/plugins/ambient-instrument/spatial_overview.luau").read_text()
if 'fill = workspace.key == state.selection and "primary_container"' not in overview_source \
        or 'borderWidth = workspace.key == state.selection' in overview_source:
    raise SystemExit("Overview workspace focus is not shown with a single tonal selection signal")
if overview_source.count('fill = "surface", radius = 8') != 2:
    raise SystemExit("Overview does not provide a readable root surface in both layouts")
stage_source = (root / "scripts/beta-stage.py").read_text()
if '"scripts/after-hours.py", "scripts/beta-stage.py"' not in stage_source:
    raise SystemExit("The staged beta manager wrapper and implementation must ship together")
if 'The selected release has the manager wrapper but not its implementation' not in stage_source:
    raise SystemExit("Release archive does not reject an incomplete manager pair")
if 'Plan/stage/install/update requires the After Hours source checkout; use its audited runtime build' not in stage_source:
    raise SystemExit("Packaged manager does not explain the source-build boundary")
if '"restart-mode"' not in stage_source or "def running_mode(profile, release):" not in stage_source:
    raise SystemExit("Private behavior-mode restart lacks an identity-verified manager route")
session_guard = (root / "scripts/session-guard.py").read_text()
if "CALLER_XDG" not in session_guard or "caller_environment" not in session_guard:
    raise SystemExit("Session recovery must preserve and validate the caller XDG environment")
if "recovery_environment.update(caller_environment)" not in session_guard:
    raise SystemExit("Recovered services do not receive the original caller XDG environment")
if "env.update(caller_environment)" not in stage_source:
    raise SystemExit("Behavior-mode restart does not restore the caller XDG environment")
ids = [entry.get("id") for kind in ("desktop_widget", "widget", "shortcut", "bar_widget", "panel")
       for entry in plugin.get(kind, [])]
if len(ids) != len(set(ids)):
    raise SystemExit(f"Plugin entry IDs must be unique across entry kinds: {ids}")
atlas = tomllib.loads((root / "integrations/noctalia/plugins/system-atlas/plugin.toml").read_text())
if atlas.get("version") != "0.4.0":
    raise SystemExit("System Atlas layout revision must update its plugin version")
for fixture in ("system_atlas_review.py", "hyprbars_review.py", "hyprbars_scale_review.py",
                "application_surface_review.py", "application_colors_review.py", "staging_review.py",
                "overview_minimized_review.py", "xwayland_client_review.py",
                "fullscreen_launcher_lifecycle_review.py", "super_tab_bridge_review.py",
                "display_large_review.py", "display_medium_es_review.py",
                "workspace_output_review.py", "screenshot_freeze_review.py",
                "launcher_pins_review.py", "studio_dock_size_review.py",
                "display_compact_review.py", "super_tab_conflict_review.py",
                "xdg_launch_review.py", "composition_native_roles_review.py",
                "native_composition_completion_review.py", "compositions_review.py"):
    ast.parse((root / "tests/fixtures" / fixture).read_text())
ast.parse((root / "tests/fixtures/gtk3_theme_probe.py").read_text())
hyprbars = (root / "scripts/hyprbars-controls.lua").read_text()
if "bar_height = 36" not in hyprbars or hyprbars.count("size = 24") != 3:
    raise SystemExit("Optional Hyprbars controls must use the reviewed 36/24 logical-pixel geometry")
for action in ("minimize", "close"):
    if f' {action} {{window_address}} {{window_pid}}' not in hyprbars:
        raise SystemExit(f"Optional Hyprbars action is not bound to its owner identity: {action}")
if ' maximize {window_address} {window_pid} {window_maximized}' not in hyprbars:
    raise SystemExit("Optional Hyprbars maximize must carry the press-time state")
window_tools_service = (root / "integrations/noctalia/plugins/window-tools/minimize-service.luau").read_text()
for contract in ('desiredMaximized == true then operation = "unset"',
                 'desiredMaximized == false then operation = "set"',
                 'stateValue == 1 and "unset" or "set"'):
    if contract not in window_tools_service:
        raise SystemExit(f"Optional Hyprbars maximize/restore state mapping is missing: {contract}")
hyprbars_review = (root / "tests/fixtures/hyprbars_review.py").read_text()
for regression in ('BAR_HEIGHT = 36', 'BUTTON_SIZE = 24', 'floating_maximized["fullscreen"] == 1',
                   'after_blocked_action["fullscreen"] == 2', 'switch_focus=True',
                   'restore_intent = f\'maximize {owner["address"]} {owner["pid"]} 1\'',
                   'plugin", "unload"', 'plugin", "load"'):
    if regression not in hyprbars_review:
        raise SystemExit(f"Missing optional Hyprbars regression check: {regression}")
composition_source = (root / "integrations/noctalia/plugins/ambient-instrument/desktop_compositions.luau").read_text()
composition_keys = set(re.findall(r'tr\("([a-z0-9_]+)"\)', composition_source))
composition_keys.update({"quiet", "quiet_tip", "everyday", "everyday_tip", "ambient_tip",
                         "system", "system_tip", "clock", "calendar", "ambient",
                         "missing_widgets", "add_widgets", "missing_tip", "apply_available",
                         "partial_applied", "instances_title", "recipes_title", "inventory_summary",
                         "present", "active", "missing", "missing_count", "missing_short", "needs",
                         "unknown_output", "widget_active", "widget_hidden", "no_instances", "study",
                         "study_tip", "portable", "portable_tip", "draft", "timer", "tasks", "schedule",
                         "quick", "battery", "system"})
tools_source = (root / "integrations/noctalia/plugins/ambient-instrument/desktop_tools_panel.luau").read_text()
tools_keys = set(re.findall(r'tr\("([a-z0-9_]+)"\)', tools_source))
tools_keys.update({"mode_everyday", "mode_ambient", "mode_gaming", "mode_unknown",
                   "mode_apply", "mode_manager_missing", "mode_restarting", "mode_restart_failed",
                   "widgets", "widgets_tip", "compositions", "compositions_tip",
                   "displays", "displays_tip", "input", "input_tip", "system",
                   "system_tip", "clipboard", "clipboard_tip", "studio", "studio_tip",
                   "guide", "guide_tip", "settings", "settings_tip", "close", "unavailable"})
if 'AFTER_HOURS_BETA_MANAGER' not in tools_source or '"restart-mode"' not in tools_source:
    raise SystemExit("Desktop Tools does not expose the private behavior-mode restart")
compositor_source = (root / "integrations/noctalia/plugins/ambient-instrument/compositor_preferences.luau").read_text()
compositor_keys = set(re.findall(r'tr\("([a-z0-9_]+)"\)', compositor_source))
compositor_keys.update({"touchpad_tap", "touchpad_tap_detail", "touchpad_typing",
                        "touchpad_typing_detail", "touchpad_clickfinger",
                        "touchpad_clickfinger_detail"})
for locale in ("en", "es"):
    catalog = json.loads((root / "integrations/noctalia/plugins/ambient-instrument/translations" / f"{locale}.json").read_text())
    missing = sorted(f"compositions.{key}" for key in composition_keys
                     if f"compositions.{key}" not in catalog)
    if missing:
        raise SystemExit(f"Missing {locale} desktop-composition translations: {missing}")
    missing = sorted(f"tools.{key}" for key in tools_keys if f"tools.{key}" not in catalog)
    if missing:
        raise SystemExit(f"Missing {locale} desktop-tools translations: {missing}")
    missing = sorted(f"compositor.{key}" for key in compositor_keys
                     if f"compositor.{key}" not in catalog)
    if missing:
        raise SystemExit(f"Missing {locale} compositor-preference translations: {missing}")
if 'media_player = "media"' not in composition_source or 'sysmon = "system"' not in composition_source:
    raise SystemExit("Native media_player/sysmon widgets are not recognized by composition presets")
if "placement_width" in composition_source or "placement_height" in composition_source:
    raise SystemExit("Desktop composition writes fields outside the Noctalia 5.6 native widget schema")
if any(token in composition_source for token in (
        "desktop-compositions.json", "copyToClipboard", "clipboardText", "snapshotComposition")):
    raise SystemExit("Desktop composition stores a second layout library outside native Settings")
if "desktop-composition-transaction.json" not in composition_source or "restoreSteps" not in composition_source:
    raise SystemExit("Desktop composition does not retain its reversible transaction journal")
for role in ("editorial_clock", "agenda", "day_board", "pomodoro", "weekly_schedule", "quick_access"):
    if f'after-hours/ambient-instrument:{role}' not in composition_source:
        raise SystemExit(f"Desktop composition does not recognize local widget role: {role}")
grid_a = (root / "integrations/noctalia/plugins/ambient-instrument/widget_grid.luau").read_text()
grid_b = (root / "integrations/noctalia/plugins/system-atlas/widget_grid.luau").read_text()
if grid_a != grid_b or 'column = 304' not in grid_a or 'gap = 16' not in grid_a:
    raise SystemExit("After Hours plugin packages do not share the same grid contract")
if 'noctalia.getenv("AFTER_HOURS_NOCTALIA_MODE")' not in tools_source:
    raise SystemExit("Desktop Tools does not show the actual session behavior mode")
if 'openBuiltinPanel("control-center", "system")' not in tools_source or 'openBuiltinPanel("clipboard")' not in tools_source:
    raise SystemExit("Native System and Clipboard routes are not available from Desktop Tools")
if 'tool("displays", "device-desktop", "displays_tip"' not in tools_source:
    raise SystemExit("Desktop Tools does not expose the Displays panel")
guide_source = (root / "integrations/noctalia/plugins/ambient-instrument/guide_panel.luau").read_text()
if re.search(r"atlas|quickshell|\bqs\s+ipc", guide_source, re.IGNORECASE):
    raise SystemExit("Guide still points to a retired Atlas or Quickshell route")
if 'panelRoute("after-hours/ambient-instrument:displays")' not in guide_source:
    raise SystemExit("Guide does not expose the Displays panel")
if not (root / "integrations/noctalia/applications/after-hours-displays.desktop").is_file():
    raise SystemExit("Launcher cannot discover the Arrange displays action")
studio_source = (root / "integrations/noctalia/plugins/ambient-instrument/theme_picker_panel.luau").read_text()
if 'operation("config", "dock.icon_size"' not in studio_source:
    raise SystemExit("STUDIO does not write dock.icon_size through the native configuration ledger")
if 'noctalia.getSetting("desktop_widgets.widget_order")' not in studio_source or \
        'noctalia.getSetting("desktop_widgets.widget")' not in studio_source or \
        'function configuredWidgetsSummary()' not in studio_source:
    raise SystemExit("STUDIO widget summary is not derived from native desktop_widgets state")
if 'variant = "outline"' not in studio_source or 'pending and "primary" or "ghost"' not in studio_source:
    raise SystemExit("STUDIO controls do not distinguish available actions and pending Apply")
for locale in ("en", "es"):
    catalog = json.loads((root / "integrations/noctalia/plugins/ambient-instrument/translations" / f"{locale}.json").read_text())
    for key in ("widgets_summary", "widget_clock", "widget_calendar", "widget_volume", "widgets_none"):
        if f"studio.{key}" not in catalog:
            raise SystemExit(f"Missing {locale} STUDIO translation: studio.{key}")
composition_manifest = (root / "integrations/noctalia/plugins/ambient-instrument/plugin.toml").read_text()
if 'height = "content"' not in composition_manifest or "max_height = 680" not in composition_manifest:
    raise SystemExit("Desktop composition panel does not use a bounded content height")
preference_source = (root / "scripts/compositor-preferences.py").read_text()
for key in ("touchpad_tap_to_click", "touchpad_disable_while_typing", "touchpad_clickfinger_behavior"):
    if f'"{key}"' not in preference_source:
        raise SystemExit(f"Missing reversible touchpad preference: {key}")
PY

rg -q '^capsule = true$' "$repo_dir/integrations/noctalia/profiles/after-hours-observatory.toml"
rg -q '^members = \["launcher", "workspaces", "after-hours/ambient-instrument:overview"\]$' "$repo_dir/integrations/noctalia/profiles/after-hours-viaduct.toml"
rg -q '^capsule = false$' "$repo_dir/integrations/noctalia/profiles/after-hours-viaduct.toml"
rg -q '^background_opacity = 0\.14$' "$repo_dir/integrations/noctalia/profiles/after-hours-viaduct.toml"
rg -q 'grid_order=\(grid_clock "\$calendar_id"\)' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'behavior_mode" == everyday \|\| "\$behavior_mode" == ambient' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'panel = "after-hours/ambient-instrument:media_ribbon"' "$repo_dir/integrations/noctalia/profiles/after-hours-observatory.toml"
rg -q '^id = "media_ribbon"$' "$plugin_dir/plugin.toml"
test -s "$plugin_dir/media_ribbon.luau"
rg -q 'flagship_calendar' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'responsive_widget_defaults' "$repo_dir/scripts/noctalia-session.sh"
test -s "$repo_dir/tests/fixtures/profile_matrix_review.py"
test -s "$repo_dir/tests/fixtures/native_composition_completion_review.py"
if rg -q 'flagship_clock' "$repo_dir/scripts/noctalia-session.sh"; then
  printf 'Obsolete flagship clock generator remains in the session helper.\n' >&2
  exit 1
fi
rg -q -- '--window-treatment' "$repo_dir/scripts/noctalia-session.sh"
rg -q '^  private-alpha ' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'runtime-experimental' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'AFTER_HOURS_NOCTALIA_MODE' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'desktop-widgets-hide' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'AFTER_HOURS_OVERVIEW_COMMAND' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'restore_overview_binding' "$repo_dir/scripts/noctalia-session.sh"
rg -q 'compositor_liveness' "$repo_dir/scripts/session-guard.py"
rg -q 'recover-current-dead' "$repo_dir/scripts/session-guard.py"
rg -q 'service-recovery.pending' "$repo_dir/scripts/session-guard.py"
rg -q '"recover"' "$repo_dir/scripts/after-hours.py"
rg -q 'no-super-in-gaming' "$repo_dir/scripts/beta-stage.py"
rg -q 'session-keybindings.lua' "$repo_dir/scripts/beta-stage.py"
rg -q 'description = "After Hours overview"' "$repo_dir/scripts/session-keybindings.lua"
rg -q 'hl.dsp.window.drag\(\)' "$repo_dir/config/hypr/hyprland.lua"
rg -q 'hl.dsp.window.resize\(\)' "$repo_dir/config/hypr/hyprland.lua"
rg -q 'sessionMode ~= "everyday"' "$plugin_dir/scene.luau"
rg -q '^reserve_space = true$' "$repo_dir/integrations/noctalia/profiles/after-hours-observatory.toml"
rg -q '^layer = "top"$' "$repo_dir/integrations/noctalia/profiles/after-hours-observatory.toml"
rg -q '^layer = "top"$' "$repo_dir/integrations/noctalia/profiles/after-hours-tidal.toml"
rg -q '^custom_palette = "Dusk"$' "$repo_dir/integrations/noctalia/profiles/after-hours-dusk.toml"
rg -q '^layer = "top"$' "$repo_dir/integrations/noctalia/profiles/after-hours-dusk.toml"
test -s "$repo_dir/assets/backgrounds/noctalia-creative/ambient-instrument-night-transit.svg"
test -s "$repo_dir/assets/backgrounds/noctalia-creative/dusk.png"
test -s "$repo_dir/assets/backgrounds/noctalia-creative/dusk.SOURCES.md"
for preview in observatory paper atelier tidal; do
  test -s "$repo_dir/assets/backgrounds/noctalia-creative/previews/${preview}-composition.svg"
done

if command -v xmllint >/dev/null 2>&1; then
  xmllint --noout "$repo_dir/assets/backgrounds/noctalia-creative/ambient-instrument-night-transit.svg"
  for preview in observatory paper atelier tidal; do
    xmllint --noout "$repo_dir/assets/backgrounds/noctalia-creative/previews/${preview}-composition.svg"
  done
fi
sh -n "$repo_dir/scripts/noctalia-msg.sh"
sh -n "$repo_dir/scripts/after-hours-screenshot.sh"
sh "$repo_dir/tests/noctalia_msg_resolution_test.sh"
rg -q 'Noctalia is unavailable from this compositor environment' "$repo_dir/scripts/after-hours-screenshot.sh"
rg -q 'screenshot-region' "$repo_dir/scripts/after-hours-screenshot.sh"
printf 'Repository hygiene checks passed.\n'

for contract in widget_contract widget_grid; do
    cmp "integrations/noctalia/plugins/ambient-instrument/$contract.luau" \
        "integrations/noctalia/plugins/system-atlas/$contract.luau"
done
