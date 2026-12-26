#!/usr/bin/env bash
set -euo pipefail
umask 077

# Reversible, persistent-but-isolated Noctalia session for After Hours.
# It owns only the explicitly detected After Hours/Noctalia processes and
# records enough state to restore the previous shell on exit or failure.

usage() {
    cat <<'EOF'
Usage: noctalia-session.sh <command> [options]

Commands:
  start [--theme NAME] [--mode MODE] [--experimental]
                           start the isolated Noctalia session in the foreground
  private-alpha [--theme NAME] [--mode MODE]
                           start the registered patched runtime with daily defaults
  stop                     stop only the recorded temporary Noctalia process
  restore                  stop Noctalia and restore the shell/services detected before start
  recover-stale            remove verified records from a dead older session
  status                   show runtime, ownership and process state
  runtime PATH             validate and remember the official runtime path
  runtime-experimental PATH
                           validate and remember the patched runtime path
  theme NAME               switch the seed theme, preserving native Settings state
  backup                   make a timestamped backup of the isolated profile
  export [--output PATH]   export merged Noctalia settings without credentials

Options:
  --theme NAME             atelier, tidal, paper, observatory, viaduct or dusk (start defaults to paper)
  --window-treatment       apply the reversible flagship window appearance during start
  --app-colors             use the current palette for new Guide terminal launches
  --native-window-switcher opt into Noctalia's native Alt+Tab selector for this session
  --mode MODE              ambient, everyday or gaming (default: everyday)
  --experimental           use the separately registered patched runtime
  --runtime PATH           approved Noctalia binary; also accepts NOCTALIA_BIN
  --fresh                  create the isolated profile if absent; never deletes an existing one
  --help                   show this help

The session is not enabled at login. It uses a persistent XDG state directory
outside the repository and keeps native Noctalia Settings as the higher-priority
user state. Press Ctrl-C during start to stop Noctalia and restore the previous
shell.

After registering an approved extracted runtime once, subsequent starts need
only the theme option:

  $0 runtime /path/to/noctalia
  $0 runtime-experimental /path/to/patched/noctalia
  $0 private-alpha --theme observatory
EOF
}

repo_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
home_dir=${HOME:?HOME must be set for the isolated session}
state_root=${AFTER_HOURS_NOCTALIA_HOME:-${XDG_STATE_HOME:-$home_dir/.local/state}/after-hours/noctalia-foundation}
config_root="$state_root/config/noctalia"
state_home="$state_root/state"
data_home="$state_root/data"
cache_home="$state_root/cache"
record_file="$state_root/session-state.json"
pid_file="$state_root/noctalia.pid"
log_file="$state_root/noctalia.log"
profile_file="$config_root/90-after-hours-profile.toml"
overlay_file="$config_root/95-after-hours-foundation.toml"
runtime_file="$state_root/runtime.path"
experimental_runtime_file="$state_root/runtime.experimental.path"
lock_file="$state_root/session.lock"
window_record_file="$state_root/window-treatment.active"
super_record_file="$state_root/super-launcher.active"
overview_binding_record_file="$state_root/overview-binding.active"
window_switcher_record_file="$state_root/window-switcher.active"
compositor_preferences_record_file="$state_root/compositor-preferences.active"
compositor_preferences_helper="$repo_dir/scripts/compositor-preferences.py"
export_path=
window_treatment=0
app_colors=0
super_launcher=0
super_in_gaming=1
native_window_switcher=0
ready_fd=${AFTER_HOURS_READY_FD:-}
unset AFTER_HOURS_READY_FD
[[ -z "$ready_fd" || "$ready_fd" =~ ^[0-9]+$ && "$ready_fd" -gt 2 && "$ready_fd" != 7 && "$ready_fd" != 9 ]] || exit 2
runtime_assets_dir=
runtime_library_assets_dir=

runtime_path=${NOCTALIA_BIN:-}
theme=paper
theme_explicit=0
behavior_mode=everyday
runtime_variant=official
command_name=${1:-status}
shift || true

if [[ "$command_name" == runtime || "$command_name" == runtime-experimental ]]; then
    [[ $# -eq 1 ]] || { usage >&2; exit 2; }
    runtime_path=$1
    [[ "$command_name" == runtime-experimental ]] && runtime_variant=experimental
    set --
fi

while [[ $# -gt 0 ]]; do
    case "$1" in
        --theme)
            [[ $# -ge 2 ]] || { usage >&2; exit 2; }
            theme=$2
            theme_explicit=1
            shift 2
            ;;
        --window-treatment)
            window_treatment=1
            shift
            ;;
        --app-colors)
            app_colors=1
            shift
            ;;
        --super-launcher)
            super_launcher=1
            shift
            ;;
        --no-super-in-gaming)
            super_in_gaming=0
            shift
            ;;
        --native-window-switcher)
            native_window_switcher=1
            shift
            ;;
        --mode)
            [[ $# -ge 2 ]] || { usage >&2; exit 2; }
            behavior_mode=$2
            shift 2
            ;;
        --experimental)
            runtime_variant=experimental
            shift
            ;;
        --official)
            runtime_variant=official
            shift
            ;;
        --runtime)
            [[ $# -ge 2 ]] || { usage >&2; exit 2; }
            runtime_path=$2
            shift 2
            ;;
        --fresh) shift ;;
        --output)
            [[ "$command_name" == export && $# -ge 2 ]] || { usage >&2; exit 2; }
            export_path=$2
            shift 2
            ;;
        atelier|tidal|paper|observatory|viaduct|dusk)
            [[ "$command_name" == theme ]] || { usage >&2; exit 2; }
            theme=$1
            theme_explicit=1
            shift
            ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

case "$theme" in
    atelier|tidal|paper|observatory|viaduct|dusk) ;;
    *) echo "Unknown theme: $theme (use atelier, tidal, paper, observatory, viaduct or dusk)." >&2; exit 2 ;;
esac

case "$behavior_mode" in
    ambient|everyday|gaming) ;;
    *) echo "Unknown mode: $behavior_mode (use ambient, everyday or gaming)." >&2; exit 2 ;;
esac

source "$repo_dir/scripts/noctalia-assets.sh"
source "$repo_dir/scripts/desktop-roles.sh"

session_guard() {
    python3 "$repo_dir/scripts/session-guard.py" "$1" "$state_root" "${@:2}"
}

# A review must never fall back to a live profile, even on a failed launch.
if [[ ( -n "${AH_REVIEW_RUNTIME:-}" || "${XDG_RUNTIME_DIR:-}" == /tmp/ah-review.* ) &&
      "$command_name" != recover-stale ]]; then
    session_guard check
fi

mkdir_state() {
    mkdir -p "$config_root" "$state_home" "$data_home" "$cache_home" "$state_root/backups"
}

acquire_lock() {
    mkdir_state
    exec 9>"$lock_file"
    flock -w "${1:-0}" 9 || { echo "Another Noctalia session operation is active: $state_root" >&2; exit 4; }
}

resolve_runtime() {
    local selected_runtime_file="$runtime_file" expected_hash=
    if [[ "$runtime_variant" == experimental ]]; then
        selected_runtime_file="$experimental_runtime_file"
    fi
    if [[ -z "$runtime_path" && -f "$selected_runtime_file" ]]; then
        runtime_path=$(sed -n '1p' "$selected_runtime_file")
        expected_hash=$(sed -n '2p' "$selected_runtime_file")
    fi
    if [[ -z "$runtime_path" ]]; then
        [[ "$runtime_variant" == official ]] || {
            echo 'No registered experimental Noctalia runtime was found.' >&2
            echo "Register it once with: $0 runtime-experimental /path/to/noctalia" >&2
            exit 3
        }
        runtime_path=$(command -v noctalia || true)
    fi
    [[ -n "$runtime_path" && -x "$runtime_path" ]] || {
        cat >&2 <<'EOF'
No approved Noctalia runtime was found.
Provide NOCTALIA_BIN=/path/to/noctalia or pass --runtime PATH.
The project does not install the package automatically.
EOF
        exit 3
    }
    runtime_path=$(realpath -e -- "$runtime_path")
    [[ "$runtime_path" != *$'\n'* ]] || exit 3
    if [[ -n "$expected_hash" && "$(sha256sum < "$runtime_path" | cut -d' ' -f1)" != "$expected_hash" ]]; then
        echo 'The registered executable changed. Verify the replacement and register it explicitly.' >&2
        exit 3
    fi
    local version
    version=$("$runtime_path" --version 2>/dev/null | sed -n 's/.*v\([0-9][0-9.]*\).*/\1/p' | head -n1 || true)
    [[ -n "$version" ]] || { echo "Could not read Noctalia version from $runtime_path." >&2; exit 3; }
    case "$version" in
        5.6.*) ;;
        *)
            echo "Unsupported Noctalia runtime $version; this integration was validated on 5.6.x." >&2
            echo "Use an explicitly validated runtime or update the profile decision first." >&2
            exit 3
            ;;
    esac
    resolve_noctalia_assets "$runtime_path" || exit 3
    printf '%s\n' "$version"
}

with_xdg() {
    local runtime_prefix runtime_data_dir
    runtime_prefix=$(CDPATH= cd -- "$(dirname -- "$runtime_path")/.." && pwd)
    runtime_data_dir="$runtime_prefix/share"
    export NOCTALIA_CONFIG_HOME="$state_root/config"
    export NOCTALIA_STATE_HOME="$state_home"
    export NOCTALIA_DATA_HOME="$data_home"
    export NOCTALIA_CACHE_HOME="$cache_home"
    # Keep the caller's application environment available to the patched
    # Noctalia DesktopEntry launch path. session-guard replaces XDG_*_HOME
    # only in the Noctalia child; these values let an app launched by its dock
    # or launcher return to the original profile instead of inheriting the
    # temporary shell profile.
    export AFTER_HOURS_APP_XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
    export AFTER_HOURS_APP_XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
    export AFTER_HOURS_APP_XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
    export AFTER_HOURS_APP_XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
    export AFTER_HOURS_APP_XDG_DATA_DIRS="${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
    # Search desktop entries from the original application environment.
    local data_dirs=${XDG_DATA_DIRS:-/usr/local/share:/usr/share}
    if [[ -d "$runtime_data_dir" ]]; then data_dirs="$runtime_data_dir:$data_dirs"; fi
    export XDG_DATA_DIRS="$data_home:${XDG_DATA_HOME:-$HOME/.local/share}:$data_dirs"
    export NOCTALIA_APP_ASSETS_DIR="$runtime_assets_dir"
    export AFTER_HOURS_NOCTALIA_MODE="$behavior_mode"
    export AFTER_HOURS_CALLER_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
    export AFTER_HOURS_OPEN_ROLE="$repo_dir/scripts/noctalia-open.sh"
    export AFTER_HOURS_SETTINGS_OPEN="$repo_dir/scripts/noctalia-settings-open.sh"
    if [[ -f "$repo_dir/scripts/beta-stage.py" ]]; then
        export AFTER_HOURS_BETA_MANAGER="$repo_dir/scripts/beta-stage.py"
    else
        unset AFTER_HOURS_BETA_MANAGER
    fi
    export AFTER_HOURS_DISPLAY_LAYOUT="$repo_dir/scripts/monitor-layout.py"
    export AFTER_HOURS_COMPOSITOR_PREFERENCES="$compositor_preferences_helper"
    export AFTER_HOURS_APP_COLORS="$app_colors"
    export AFTER_HOURS_SUPER_LAUNCHER="$super_launcher"
    export AFTER_HOURS_SUPER_IN_GAMING="$super_in_gaming"
    export AFTER_HOURS_SUPER_SOURCE="$repo_dir/scripts/super-launcher.lua"
    export AFTER_HOURS_SUPER_COMMAND="$(jq -nr --arg exe "$runtime_path" '($exe | @sh) + " msg panel-toggle launcher"')"
    export AFTER_HOURS_OVERVIEW_SOURCE="$repo_dir/scripts/session-keybindings.lua"
    export AFTER_HOURS_OVERVIEW_COMMAND="$(jq -nr --arg exe "$runtime_path" --arg helper "$repo_dir/scripts/noctalia-overview.sh" '[$helper, $exe] | @sh')"
    export AFTER_HOURS_NATIVE_WINDOW_SWITCHER="$native_window_switcher"
    export AFTER_HOURS_WINDOW_SWITCHER_SOURCE="$repo_dir/scripts/session-keybindings.lua"
    export AFTER_HOURS_WINDOW_SWITCHER_COMMAND="$(jq -nr --arg exe "$runtime_path" '($exe | @sh) + " msg window-switcher hold"')"
    if [[ -n "$runtime_library_assets_dir" ]]; then
        export NOCTALIA_LIBRARY_ASSETS_DIR="$runtime_library_assets_dir"
    else
        unset NOCTALIA_LIBRARY_ASSETS_DIR
    fi
    # The local plugin invokes Noctalia's documented IPC CLI for transport
    # controls. Make an explicitly supplied extracted runtime discoverable
    # without changing the user's login environment or installing a wrapper.
    export PATH="$(dirname -- "$runtime_path"):$PATH"
}

atomic_copy() {
    local source=$1 target=$2 tmp
    tmp="${target}.tmp.$$"
    cp -- "$source" "$tmp"
    chmod 600 "$tmp"
    mv -f -- "$tmp" "$target"
}

toml_quote() {
    local value=$1
    value=${value//\\/\\\\}
    value=${value//\"/\\\"}
    printf '"%s"' "$value"
}

window_treatment_command() {
    local action=$1 variant=other code
    if grep -Fxq "[bar.viaduct]" "$profile_file"; then variant=viaduct; fi
    if grep -Fxq "[bar.paper]" "$profile_file"; then variant=paper; fi
    [[ "$action" == apply || "$action" == restore ]] || return 1
    code=$(<"$repo_dir/scripts/window-treatment.lua")
    session_guard check || return 1
    hyprctl eval "(function() $code
end)()(\"$action\",\"$variant\")" | grep -Fxq ok
}

apply_window_treatment() {
    printf '%s\n' "$HYPRLAND_INSTANCE_SIGNATURE" > "$window_record_file"
    window_treatment_command apply || return 1
    printf 'Temporary window treatment active.\n'
}

restore_window_treatment() {
    [[ -f "$window_record_file" ]] || return 0
    [[ "$(<"$window_record_file")" == "$HYPRLAND_INSTANCE_SIGNATURE" ]] || return 1
    window_treatment_command restore || return 1
    rm -f -- "$window_record_file"
    printf 'Restored unchanged window options.\n'
}

begin_compositor_preferences() {
    [[ -x "$compositor_preferences_helper" ]] || {
        echo 'The reversible compositor-preferences helper is missing.' >&2
        return 1
    }
    python3 "$compositor_preferences_helper" begin >/dev/null
}

restore_compositor_preferences() {
    [[ -e "$compositor_preferences_record_file" ]] || return 0
    [[ -x "$compositor_preferences_helper" ]] || return 1
    python3 "$compositor_preferences_helper" restore >/dev/null
}

super_launcher_command() {
    local action=$1 quoted='""' code
    if [[ "$action" == apply ]]; then
        # A fixed argv for the shell command, then quote it as a Lua string.
        quoted=$(jq -n --arg exe "$runtime_path" '($exe | @sh) + " msg panel-toggle launcher"')
    fi
    code=$(<"$repo_dir/scripts/super-launcher.lua")
    session_guard check || return 1
    hyprctl eval "(function(...) $code
end)(\"$action\",$quoted)" | grep -Fxq ok
}

apply_super_launcher() {
    local binds
    binds=$(hyprctl -j binds) || return 1
    if ! jq -e 'all(.[]; .submap != "" or
        (((.key // "") | ascii_downcase) as $key | $key != "super_l" and $key != "super_r")
        and .keycode != 133 and .keycode != 134)' <<< "$binds" >/dev/null; then
        printf 'Super already has a standalone binding. Keeping the existing binding.\n'
        return 0
    fi
    printf '%s\n' "$HYPRLAND_INSTANCE_SIGNATURE" > "$super_record_file"
    super_launcher_command apply
}

restore_super_launcher() {
    [[ -f "$super_record_file" ]] || return 0
    [[ "$(<"$super_record_file")" == "$HYPRLAND_INSTANCE_SIGNATURE" ]] || return 1
    super_launcher_command restore || return 1
    rm -f -- "$super_record_file"
}

overview_binding_command() {
    local action=$1 quoted='""' code
    if [[ "$action" == apply ]]; then
        quoted=$(jq -n --arg exe "$runtime_path" --arg helper "$repo_dir/scripts/noctalia-overview.sh" \
            '[$helper, $exe] | @sh')
    fi
    code=$(<"$repo_dir/scripts/session-keybindings.lua")
    session_guard check || return 1
    hyprctl eval "(function(...) $code
end)(\"$action\",$quoted)" | grep -Fxq ok
}

apply_overview_binding() {
    [[ -f "$repo_dir/scripts/session-keybindings.lua" ]] || return 1
    local binds external_count
    binds=$(hyprctl -j binds) || return 1
    external_count=$(jq '[.[] | select(.modmask == 64 and ((.key // "") | ascii_upcase) == "TAB"
        and (.submap // "") == ""
        and .description != "After Hours baseline overview"
        and .description != "After Hours overview")] | length' <<<"$binds") || return 1
    if [[ "$external_count" -gt 0 ]]; then
        overview_binding_command suspend || return 1
        printf 'Super+Tab has %s external bind(s); left them intact and suspended the After Hours callback. Remove or comment the duplicate source bind, or use one updated bridge.\n' \
            "$external_count" >&2
    else
        overview_binding_command apply || return 1
    fi
    printf '%s\n' "$HYPRLAND_INSTANCE_SIGNATURE" > "$overview_binding_record_file" || {
        overview_binding_command restore || true
        return 1
    }
}

restore_overview_binding() {
    [[ -f "$overview_binding_record_file" ]] || return 0
    [[ "$(<"$overview_binding_record_file")" == "$HYPRLAND_INSTANCE_SIGNATURE" ]] || return 1
    overview_binding_command restore || return 1
    rm -f -- "$overview_binding_record_file"
}

window_switcher_binding_command() {
    local action=$1 quoted='""' code command
    if [[ "$action" == window-switcher-apply ]]; then
        command=$(jq -nr --arg exe "$runtime_path" '($exe | @sh) + " msg window-switcher"')
        quoted=$(jq -n --arg command "$command" '$command')
    fi
    code=$(<"$repo_dir/scripts/session-keybindings.lua")
    session_guard check || return 1
    hyprctl eval "(function(...) $code
end)(\"$action\",$quoted)" | grep -Fxq ok
}

apply_window_switcher_binding() {
    [[ "$native_window_switcher" == 1 ]] || return 0
    local binds
    binds=$(hyprctl -j binds) || return 1
    if ! jq -e '([.[] | select(.key == "TAB" and (.submap // "") == "" and .modmask == 8)] as $next
        | [.[] | select(.key == "TAB" and (.submap // "") == "" and .modmask == 9)] as $reverse
        | ($next | length) == 1 and ($reverse | length) == 1
          and $next[0].description == "After Hours baseline Alt+Tab"
          and $reverse[0].description == "After Hours baseline Alt+Shift+Tab")' <<<"$binds" >/dev/null; then
        printf 'Alt+Tab has an external or ambiguous binding; native WindowSwitcher opt-in was skipped without changing any bind.\n' >&2
        return 0
    fi
    window_switcher_binding_command window-switcher-apply || return 1
    printf '%s\n' "$HYPRLAND_INSTANCE_SIGNATURE" > "$window_switcher_record_file" || {
        window_switcher_binding_command window-switcher-restore || true
        return 1
    }
}

restore_window_switcher_binding() {
    [[ -f "$window_switcher_record_file" ]] || return 0
    [[ "$(<"$window_switcher_record_file")" == "$HYPRLAND_INSTANCE_SIGNATURE" ]] || return 1
    window_switcher_binding_command window-switcher-restore || return 1
    rm -f -- "$window_switcher_record_file"
}

report_capture_binding_conflict() {
    local binds
    binds=$(hyprctl -j binds) || return 0
    if jq -e 'any(.[]; .modmask == 65 and ((.key // "") | ascii_upcase) == "S"
          and .dispatcher == "HL.Dispatcher(exec_cmd)")
        and any(.[]; .modmask == 65 and ((.key // "") | ascii_upcase) == "S"
          and .dispatcher == "HL.Dispatcher(move)")' <<<"$binds" >/dev/null; then
        printf 'Super+Shift+S has simultaneous screenshot and move bindings; keeping both registrations intact.\n'
        printf 'Resolve the conflict in the source Hyprland config; runtime unbind would also erase the foreign action.\n'
    fi
}

backup_profile() {
    mkdir_state
    local stamp destination
    stamp=$(date -u +%Y%m%dT%H%M%SZ)
    destination=$(mktemp -d "$state_root/backups/$stamp.XXXXXX")
    if [[ -d "$config_root" ]]; then cp -a -- "$config_root" "$destination/config"; fi
    if [[ -d "$state_home" ]]; then cp -a -- "$state_home" "$destination/state"; fi
    printf '%s\n' "$destination"
}

ensure_seed() {
    seeded_new_profile=0
    mkdir_state
    if [[ ! -f "$profile_file" ]]; then
        seeded_new_profile=1
        atomic_copy "$repo_dir/integrations/noctalia/profiles/after-hours-$theme.toml" "$profile_file"
        printf 'Seeded isolated Noctalia profile: %s\n' "$theme"
        printf '%s\n' "$theme" > "$state_root/apply-background"
    else
        local known
        for known in atelier tidal paper observatory viaduct dusk; do
            if grep -Fxq "[bar.$known]" "$profile_file"; then theme=$known; break; fi
        done
        printf 'Preserving existing native profile and Settings state. Use %s theme NAME to switch it.\n' "$0"
    fi
    mkdir -p "$config_root/palettes"
    for palette in "$repo_dir"/integrations/noctalia/palettes/*.json; do
        atomic_copy "$palette" "$config_root/palettes/$(basename -- "$palette")"
    done
    mkdir -p "$data_home/applications"
    local entry
    for entry in "$repo_dir"/integrations/noctalia/applications/*.desktop; do
        atomic_copy "$entry" "$data_home/applications/$(basename -- "$entry")"
    done
}

default_favorite_ids() {
    local role
    for role in terminal files browser; do
        desktop_role_id "$role" || continue
    done
}

default_launcher_pin_ids() {
    local role id
    for role in terminal files browser system-monitor; do
        desktop_role_id "$role" || continue
    done
    # These two local DesktopEntry actions are installed with the After Hours
    # session and remain removable through Noctalia's native Pinned view.
    for id in after-hours-settings after-hours-studio; do
        desktop_entry_path "$id" >/dev/null || continue
        printf '%s\n' "$id"
    done
}

toml_string_array() {
    local first=1 id
    printf '['
    for id in "$@"; do
        [[ "$first" -eq 1 ]] || printf ', '
        printf '%s' "$(toml_quote "$id")"
        first=0
    done
    printf ']'
}

# Defaults live in the generated overlay only. A native Settings list,
# including an intentionally empty one, takes precedence over it.
write_default_favorites() {
    local -a favorite_ids=()
    if awk '/^\[/ {dock = ($0 == "[dock]")} dock && /^[[:space:]]*pinned[[:space:]]*=/ {found=1}
        END {exit !found}' "$profile_file"; then return 0; fi
    mapfile -t favorite_ids < <(default_favorite_ids)
    if [[ "${#favorite_ids[@]}" -gt 0 ]]; then
        printf 'pinned = %s\n' "$(toml_string_array "${favorite_ids[@]}")"
    fi
}

write_default_launcher_pins() {
    local -a pin_ids=()
    local file
    for file in "$profile_file" "$state_home/noctalia/settings.toml"; do
        [[ -f "$file" ]] || continue
        if awk '/^\[/ {launcher = ($0 == "[shell.launcher]")} launcher && /^[[:space:]]*pinned[[:space:]]*=/ {found=1}
            END {exit !found}' "$file"; then return 0; fi
    done
    mapfile -t pin_ids < <(default_launcher_pin_ids)
    [[ "${#pin_ids[@]}" -gt 0 ]] || return 0
    printf '[shell.launcher]\npinned = %s\n\n' "$(toml_string_array "${pin_ids[@]}")"
}

# First-run defaults in the native widget schema. The editor can override
# position, size and material independently for every named widget.
seed_grid_widget() {
    local id=$1 kind=$2 output=$3 x=$4 y=$5 width=$6 height=$7
    printf '[desktop_widgets.widget.%s]\n' "$id"
    printf 'type = %s\noutput = %s\ncx = %s\ncy = %s\nbox_width = %s\nbox_height = %s\nrotation = 0\n\n' \
        "$(toml_quote "$kind")" "$(toml_quote "$output")" "$x" "$y" "$width" "$height"
    printf '[desktop_widgets.widget.%s.settings]\n' "$id"
    printf 'background = true\nbackground_color = "surface_container"\nbackground_opacity = 0.96\nbackground_radius = 12.0\nbackground_padding = 10.0\n'
}

generate_overlay() {
    local plugin_root="$repo_dir/integrations/noctalia/plugins"
    local monitors_json monitor_count index name x y calendar_output calendar_width calendar_height
    local responsive_widget_defaults=0 primary_width primary_height widget_x widget_y
    local widget_default_width=280 widget_default_height=320
    local seed_widgets=0 seed_system_atlas=0 seed_system_atlas_modules=0
    local viaduct=0 dusk=0
    grep -Fxq "[bar.viaduct]" "$profile_file" && viaduct=1
    grep -Fxq "[bar.dusk]" "$profile_file" && dusk=1
    [[ "${AFTER_HOURS_SEED_SYSTEM_ATLAS:-0}" == 1 ]] && seed_system_atlas=1
    [[ "${AFTER_HOURS_SEED_SYSTEM_ATLAS_MODULES:-0}" == 1 ]] && seed_system_atlas_modules=1
    [[ -d "$plugin_root/ambient-instrument" ]] || { echo "Original plugin is missing: $plugin_root/ambient-instrument" >&2; exit 1; }
    [[ -f "$plugin_root/system-atlas/plugin.toml" ]] || { echo "System Atlas plugin is missing: $plugin_root/system-atlas" >&2; exit 1; }
    command -v jq >/dev/null 2>&1 || { echo "jq is required to place the local widget." >&2; exit 1; }
    # Hyprland dimensions are physical before the output transform. Widget
    # centres use logical pixels relative to the output, including at x < 0.
    monitors_json=$(hyprctl monitors -j | jq 'map(select(.disabled != true) |
        . as $m | (.transform % 2 == 1) as $swap |
        .width = ((if $swap then $m.height else $m.width end) / $m.scale | floor) |
        .height = ((if $swap then $m.width else $m.height end) / $m.scale | floor))')
    monitor_count=$(jq 'length' <<<"$monitors_json")
    [[ "$monitor_count" -gt 0 ]] || { echo "No active monitors detected." >&2; exit 1; }
    if ! grep -Eq '^[[:space:]]*\[desktop_widgets([]\.]|$)' "$profile_file" &&
        ! grep -Eq '^[[:space:]]*\[desktop_widgets([]\.]|$)' "$state_home/noctalia/settings.toml" 2>/dev/null; then
        seed_widgets=1
    fi
    # The review-only seed is an explicit test request. It overlays a single
    # widget even when the selected appearance already has a desktop_widgets
    # section; normal sessions never set this variable.
    [[ "$seed_system_atlas" -eq 1 || "$seed_system_atlas_modules" -eq 1 ]] && seed_widgets=1
    # Profiles with authored widgets keep their native layout after the first
    # launch. Before Noctalia has written native Settings state, allow the
    # two fixed-coordinate studies to derive safe defaults from the actual
    # logical output. This avoids clipping on a 1366-wide output without
    # becoming a second persistent writer for user-edited widget positions.
    if [[ ! -f "$state_home/noctalia/settings.toml" ]]; then
        responsive_widget_defaults=1
    fi
    # Everyday and ambient keep the calendar compact so the artwork and the
    # media field retain breathing room; this is a first-run seed only. Native
    # Settings remains authoritative afterwards.
    if [[ "$behavior_mode" == everyday || "$behavior_mode" == ambient ]]; then
        widget_default_width=260
        widget_default_height=298
    fi

    {
        printf '# Generated outside the repository for this experimental session.\n'
        # A seed wallpaper is available for the first frame and for new
        # outputs. Native wallpaper paths remain higher-priority settings.
        local background_dir="$repo_dir/assets/backgrounds/noctalia-creative"
        local wallpaper
        case "$theme" in
            viaduct) wallpaper=viaduct.jpg ;;
            observatory) wallpaper=observatory-single.jpg ;;
            dusk) wallpaper=dusk.png ;;
            *) wallpaper="$theme-left.svg" ;;
        esac
        if [[ -r "$background_dir/$wallpaper" ]]; then
            printf '[wallpaper.default]\npath = %s\n\n' "$(toml_quote "$background_dir/$wallpaper")"
        fi
        printf '[plugins]\n'
        # System Atlas is enabled as a catalog entry only; it is not placed in
        # a profile automatically. The native widget editor remains the sole
        # authority for choosing its output, position and settings.
        printf 'enabled = ["after-hours/ambient-instrument", "after-hours/window-tools", "after-hours/system-atlas"]\n\n'
        printf '[[plugins.source]]\n'
        printf 'name = "after-hours-local"\nkind = "path"\nlocation = %s\nenabled = true\n\n' "$(toml_quote "$plugin_root")"
        printf '[plugin_settings."after-hours/ambient-instrument"]\n'
        printf 'asset_root = %s\n' "$(toml_quote "$repo_dir/assets/backgrounds/noctalia-creative")"
        printf '\n'
        printf '[shell]\noffline_mode = true\n\n'
        printf '[notification]\n'
        printf 'enable_daemon = true\n\n'
        printf '[desktop_widgets]\n'
        printf 'enabled = %s\n' "$([[ "$behavior_mode" == gaming ]] && printf false || printf true)"
        if [[ "$seed_widgets" -eq 1 && "$seed_system_atlas_modules" -eq 1 ]]; then
            calendar_output=$(jq -r '.[0].name' <<<"$monitors_json")
            calendar_width=$(jq -r '.[0].width' <<<"$monitors_json")
            calendar_height=$(jq -r '.[0].height' <<<"$monitors_json")
            printf 'schema_version = 2\nwidget_order = ["atlas_cpu", "atlas_memory", "atlas_gpu", "atlas_storage", "atlas_network"]\n\n'
            local -a atlas_ids=(atlas_cpu atlas_memory atlas_gpu atlas_storage atlas_network)
            local -a atlas_types=(cpu memory gpu storage network)
            local index x y
            for index in "${!atlas_ids[@]}"; do
                x=$((calendar_width * (index + 1) / 6))
                y=$((calendar_height * (index < 3 ? 38 : 62) / 100))
                printf '[desktop_widgets.widget.%s]\n' "${atlas_ids[index]}"
                printf 'type = "after-hours/system-atlas:%s"\noutput = %s\ncx = %s\ncy = %s\nbox_width = 210\nbox_height = 100\nrotation = 0\n\n' \
                    "${atlas_types[index]}" "$(toml_quote "$calendar_output")" "$x" "$y"
            done
        elif [[ "$seed_widgets" -eq 1 && "$seed_system_atlas" -eq 1 ]]; then
            calendar_output=$(jq -r '.[0].name' <<<"$monitors_json")
            calendar_width=$(jq -r '.[0].width' <<<"$monitors_json")
            calendar_height=$(jq -r '.[0].height' <<<"$monitors_json")
            printf 'schema_version = 2\nwidget_order = ["after_hours_system_atlas"]\n\n'
            printf '[desktop_widgets.widget.after_hours_system_atlas]\n'
            printf 'type = "after-hours/system-atlas:atlas"\noutput = %s\ncx = %s\ncy = %s\nbox_width = %s\nbox_height = 130\nrotation = 0\n\n' \
                "$(toml_quote "$calendar_output")" "$((calendar_width / 2))" "$((calendar_height * 39 / 100))" \
                "$((calendar_width < 900 ? 360 : 430))"
            printf '[desktop_widgets.widget.after_hours_system_atlas.settings]\n'
            printf 'density = "compact"\nshow_gpu = false\nshow_storage = false\nshow_network = false\n\n'
        elif [[ "$seed_widgets" -eq 1 && ( "$viaduct" -eq 1 || "$dusk" -eq 1 || "$theme" == paper ) ]]; then
            calendar_output=$(jq -r '.[0].name' <<<"$monitors_json")
            calendar_width=$(jq -r '.[0].width' <<<"$monitors_json")
            calendar_height=$(jq -r '.[0].height' <<<"$monitors_json")
            local grid_width=304 grid_gap=16 grid_top grid_left grid_right grid_row_height=112
            local calendar_id="${theme}_calendar"
            local -a grid_order=(grid_clock "$calendar_id")
            grid_top=$((calendar_height < 620 ? 64 : calendar_height / 5))
            grid_left=$((calendar_width / 8 + grid_width / 2))
            grid_right=$((grid_left + grid_width + grid_gap))
            if (( calendar_width >= 800 )); then
                if [[ "$behavior_mode" == ambient ]]; then grid_order+=(after_hours_scene_0); fi
            else
                grid_left=$((calendar_width / 2))
                grid_width=$((calendar_width < 336 ? calendar_width - 32 : 304))
            fi
            printf 'schema_version = 2\nwidget_order = %s\n\n' "$(toml_string_array "${grid_order[@]}")"
            printf '[desktop_widgets.grid]\nvisible = false\ncell_size = 16\nmajor_interval = 4\n\n'
            seed_grid_widget grid_clock clock "$calendar_output" "$grid_left" "$((grid_top + grid_row_height / 2))" "$grid_width" "$grid_row_height"
            printf 'format = "{:%%H:%%M}"\ncenter_text = true\ncolor = "on_surface"\n\n'
            local calendar_h=$((calendar_height < 620 ? 256 : 298))
            seed_grid_widget "$calendar_id" calendar "$calendar_output" "$grid_left" "$((grid_top + grid_row_height + grid_gap + calendar_h / 2))" "$grid_width" "$calendar_h"
            printf 'show_events = false\nshow_week_numbers = false\nshow_events_location = false\n\n'
            if (( calendar_width >= 800 )) && [[ "$behavior_mode" == ambient ]]; then
                local media_height=130
                seed_grid_widget after_hours_scene_0 after-hours/ambient-instrument:scene "$calendar_output" "$grid_right" "$((grid_top + media_height / 2))" "$grid_width" "$media_height"
                printf 'show_media = true\nhide_when_idle = true\ngrid_card = true\n\n'
            fi
        elif [[ "$seed_widgets" -eq 1 ]]; then
            printf 'schema_version = 2\n'
            printf 'widget_order = ['
            for index in $(seq 0 $((monitor_count - 1))); do
                [[ "$index" -gt 0 ]] && printf ', '
                printf '"after_hours_scene_%s"' "$index"
            done
            printf ', "flagship_calendar"]\n\n'
            calendar_output=$(jq -r '.[-1].name' <<<"$monitors_json")
            calendar_width=$(jq -r '.[-1].width' <<<"$monitors_json")
            calendar_height=$(jq -r '.[-1].height' <<<"$monitors_json")
            printf '[desktop_widgets.widget.flagship_calendar]\n'
            printf 'type = "calendar"\noutput = %s\ncx = %s\ncy = %s\nbox_width = %s\nbox_height = %s\nrotation = 0\n\n' "$(toml_quote "$calendar_output")" "$((calendar_width - 180))" "$((calendar_height * 42 / 100))" "$widget_default_width" "$widget_default_height"
            printf '[desktop_widgets.widget.flagship_calendar.settings]\n'
            printf 'show_events = false\nshow_week_numbers = false\nshow_events_location = false\nbackground = true\nbackground_color = "surface_container"\nbackground_opacity = 0.78\nbackground_radius = 16.0\nbackground_padding = 13.0\nfont_family = "Fira Sans"\n\n'
            for index in $(seq 0 $((monitor_count - 1))); do
                name=$(jq -r ".[$index].name" <<<"$monitors_json")
                # cx/cy are output-local in the desktop-widget state. Keeping the
                # placement relative to each output makes reconnects and one-screen
                # sessions portable; the connector is local runtime state only.
                x=$(jq -r ".[$index].width * 0.38 | floor" <<<"$monitors_json")
                y=$(jq -r ".[$index].height * 0.31 | floor" <<<"$monitors_json")
                printf '[desktop_widgets.widget.after_hours_scene_%s]\n' "$index"
                printf 'type = "after-hours/ambient-instrument:scene"\n'
                printf 'output = %s\n' "$(toml_quote "$name")"
                printf 'cx = %s\ncy = %s\nbox_width = 680\nbox_height = 250\nrotation = 0\n\n' "$x" "$y"
                printf '[desktop_widgets.widget.after_hours_scene_%s.settings]\n' "$index"
                printf 'show_seconds = false\nshow_media = true\nhide_when_idle = true\nbackground = false\n\n'
            done
        fi
        if [[ "$responsive_widget_defaults" -eq 1 && "$viaduct" -eq 0 ]]; then
            primary_width=$(jq -r '.[0].width' <<<"$monitors_json")
            primary_height=$(jq -r '.[0].height' <<<"$monitors_json")
            case "$theme" in
                atelier)
                    calendar_width=$widget_default_width
                    calendar_height=$widget_default_height
                    if (( primary_height < 620 )); then
                        calendar_width=260
                        calendar_height=298
                    fi
                    widget_y=$((primary_height - 120 - calendar_height / 2))
                    if (( widget_y < 220 )); then widget_y=220; fi
                    if (( widget_y > 430 )); then widget_y=430; fi
                    printf '[desktop_widgets.widget.atelier_calendar]\ncy = %s\nbox_width = %s\nbox_height = %s\n\n' \
                        "$widget_y" "$calendar_width" "$calendar_height"
                    widget_x=$((primary_width - 330))
                    if (( widget_x < 520 )); then widget_x=520; fi
                    widget_y=$((primary_height - 145))
                    if (( widget_y < 430 )); then widget_y=430; fi
                    printf '[desktop_widgets.widget.atelier_media]\ncx = %s\ncy = %s\n\n' "$widget_x" "$widget_y"
                    ;;
                tidal)
                    widget_x=$((primary_width - 260))
                    if (( widget_x < 400 )); then widget_x=400; fi
                    widget_y=$((primary_height - 100))
                    if (( widget_y < 350 )); then widget_y=350; fi
                    printf '[desktop_widgets.widget.tidal_visualizer]\ncx = %s\ncy = %s\n\n' "$widget_x" "$widget_y"
                    ;;
            esac
        fi
        printf '[dock]\n'
        write_default_favorites
        if [[ "$behavior_mode" == gaming ]]; then
            printf 'reserve_space = false\nsmart_auto_hide = true\nauto_hide = false\nlayer = "top"\n\n'
        else
            # Daily mode keeps a real exclusive zone so tiled windows never sit
            # underneath the dock. Floating and auto-hide remain user-selectable
            # through native Settings when desired.
            printf 'reserve_space = true\nsmart_auto_hide = false\nauto_hide = false\nlayer = "top"\n\n'
        fi
        write_default_launcher_pins
        # Native config merges an overlay table as a new bar if absent from the seed.
        local bar_name
        for bar_name in atelier tidal paper observatory viaduct dusk; do
            grep -Fxq "[bar.$bar_name]" "$profile_file" || continue
            printf '[bar.%s]\n' "$bar_name"
            if [[ "$behavior_mode" == gaming ]]; then
                printf 'reserve_space = false\nsmart_auto_hide = true\nauto_hide = false\nauto_hide_reserve_space = false\n\n'
            else
                printf 'reserve_space = true\nsmart_auto_hide = false\nauto_hide = false\n\n'
            fi
        done
    } > "${overlay_file}.tmp.$$"
    chmod 600 "${overlay_file}.tmp.$$"
    mv -f -- "${overlay_file}.tmp.$$" "$overlay_file"
}

stop_noctalia() (
    [[ -e "$pid_file" ]] || exit 0
    exec 8>"$state_root/stop.lock"
    flock -w 8 8 || exit 4
    session_guard stop
)

recover_record() {
    session_guard check || return 1
    stop_noctalia || return 1
    local compositor_state
    compositor_state=$(session_guard compositor-state) || return 1
    case "$compositor_state" in
        dead)
            session_guard recover-current-dead
            return
            ;;
        ambiguous)
            echo 'La recuperación no terminó: la identidad del compositor es ambigua. Se conservaron los registros y locks.' >&2
            return 1
            ;;
        alive) ;;
        *) echo 'La recuperación no terminó: el estado del compositor no es válido. No se modificaron los registros.' >&2; return 1 ;;
    esac
    local result=0
    restore_compositor_preferences || result=1
    restore_super_launcher || result=1
    restore_overview_binding || result=1
    restore_window_switcher_binding || result=1
    restore_window_treatment || result=1
    session_guard restore || result=1
    return "$result"
}

cleanup_session() {
    local result=$?
    trap - EXIT INT TERM HUP
    if ! recover_record; then
        echo 'La recuperación no terminó. Conserva los registros y vuelve a intentar restore.' >&2
        exit 1
    fi
    exit "$result"
}

wait_for_noctalia() {
    for _ in {1..50}; do
        kill -0 "$1" 2>/dev/null || return 1
        if "$runtime_path" msg status >/dev/null 2>&1; then
            session_guard ready || return 1
            return 0
        fi
        sleep 0.25
    done
    return 1
}

apply_theme_wallpapers() {
    local background_dir="$repo_dir/assets/backgrounds/noctalia-creative"
    local monitors_json monitor_count index name path
    [[ -d "$background_dir" ]] || { echo "No creative background directory: $background_dir" >&2; return 1; }
    monitors_json=$(hyprctl monitors -j 2>/dev/null || printf '[]')
    monitor_count=$(jq 'length' <<<"$monitors_json")
    [[ "$monitor_count" -gt 0 ]] || return 1
    for index in $(seq 0 $((monitor_count - 1))); do
        name=$(jq -r ".[$index].name" <<<"$monitors_json")
        if [[ "$theme" == viaduct ]]; then
            path="$background_dir/viaduct.jpg"
        elif [[ "$theme" == observatory ]]; then
            if [[ "$monitor_count" -eq 1 ]]; then
                path="$background_dir/observatory-single.jpg"
            elif [[ "$index" -eq 0 ]]; then
                path="$background_dir/observatory-left.jpg"
            else
                path="$background_dir/observatory-right.jpg"
            fi
        elif [[ "$theme" == dusk ]]; then
            path="$background_dir/dusk.png"
        elif [[ "$monitor_count" -eq 1 || "$index" -eq 0 ]]; then
            path="$background_dir/${theme}-left.svg"
        else
            path="$background_dir/${theme}-right.svg"
        fi
        "$runtime_path" msg wallpaper-set "$name" "$path" >/dev/null || return 1
    done
    printf 'Applied %s background to %s output(s).\n' "$theme" "$monitor_count"
}

restore_all() {
    if [[ -e "$state_root/session-state.env" || -e "$state_root/window-treatment.env" ]]; then
        echo 'Hay un registro de recuperación antiguo. Ejecuta restore con la versión del lanzador que lo creó.' >&2
        return 4
    fi
    [[ -e "$record_file" || -e "$window_record_file" || -e "$super_record_file" ||
       -e "$overview_binding_record_file" ||
       -e "$window_switcher_record_file" ||
       -e "$compositor_preferences_record_file" || -e "$pid_file" ]] || {
        printf 'No hay un registro activo de sesión experimental.\n'
        return
    }
    # The foreground supervisor normally restores everything itself. Wait
    # for its lock before replaying a record left by an interrupted one.
    session_guard check
    stop_noctalia
    acquire_lock 15
    # The supervisor may have received the same restore request and completed
    # cleanup while this caller waited for its lock. Treat that race as a
    # successful, idempotent restore instead of reading a deleted ownership
    # record a second time.
    [[ -e "$record_file" || -e "$window_record_file" || -e "$super_record_file" ||
       -e "$overview_binding_record_file" ||
       -e "$window_switcher_record_file" ||
       -e "$compositor_preferences_record_file" || -e "$pid_file" ]] || {
        printf 'Se restauró el estado anterior de la sesión.\n'
        return 0
    }
    recover_record
    printf 'Se restauró el estado anterior de la sesión.\n'
}

status_cmd() {
    printf 'State root: %s\n' "$state_root"
    if [[ -f "$runtime_file" ]]; then printf 'Registered runtime: %s\n' "$(sed -n '1p' "$runtime_file")"; else printf 'Registered runtime: none\n'; fi
    if [[ -f "$experimental_runtime_file" ]]; then printf 'Registered experimental runtime: %s\n' "$(sed -n '1p' "$experimental_runtime_file")"; else printf 'Registered experimental runtime: none\n'; fi
    if [[ -f "$profile_file" ]]; then printf 'Seed profile: %s\n' "$(sed -n 's/^custom_palette = "\([^"]*\)"/\1/p' "$profile_file" | head -n1)"; else printf 'Seed profile: absent\n'; fi
    if [[ -f "$pid_file" ]]; then
        printf 'Recorded Noctalia PID: %s\n' "$(jq -r '.runtime.pid // "unknown"' "$pid_file")"
    else
        printf 'Recorded Noctalia PID: none\n'
    fi
    if [[ -e "$record_file" || -e "$window_record_file" || -e "$super_record_file" ||
          -e "$overview_binding_record_file" ||
          -e "$window_switcher_record_file" ||
          -e "$compositor_preferences_record_file" ]]; then
        printf 'Session or recovery record present.\n'
    fi
    if [[ -e "$state_root/service-recovery.pending" ]]; then
        printf 'Auxiliary service recovery is pending; run after-hours recover.\n'
    fi
}

register_runtime_cmd() {
    acquire_lock
    resolve_runtime >/dev/null
    mkdir_state
    local destination="$runtime_file" label=official
    if [[ "$runtime_variant" == experimental ]]; then
        destination="$experimental_runtime_file"
        label=experimental
    fi
    local digest
    digest=$(sha256sum < "$runtime_path" | cut -d' ' -f1)
    atomic_copy <(printf '%s\n%s\n' "$runtime_path" "$digest") "$destination"
    chmod 600 "$destination"
    printf 'Registered %s Noctalia %s at %s\n' "$label" "$("$runtime_path" --version | sed -n 's/.*v\([0-9][0-9.]*\).*/\1/p' | head -n1)" "$runtime_path"
}

start_cmd() {
    [[ -n "${WAYLAND_DISPLAY:-}" ]] || { echo 'start requires an existing Wayland session.' >&2; exit 5; }
    resolve_runtime >/dev/null
    acquire_lock
    session_guard check
    if [[ -e "$pid_file" || -e "$record_file" || -e "$window_record_file" || -e "$super_record_file" ||
          -e "$overview_binding_record_file" ||
          -e "$window_switcher_record_file" ||
          -e "$compositor_preferences_record_file" ||
          -e "$state_root/session-state.env" || -e "$state_root/window-treatment.env" ]]; then
        echo 'Existe un registro de una sesión anterior. Usa primero el lanzador correspondiente para restore.' >&2
        exit 4
    fi
    ensure_seed
    generate_overlay
    (with_xdg; "$runtime_path" config validate >/dev/null)
    trap cleanup_session EXIT
    trap 'exit 130' INT TERM HUP
    session_guard begin
    if ! begin_compositor_preferences; then
        echo 'No se pudo iniciar el registro aislado de preferencias del compositor; se restaurará la sesión.' >&2
        exit 1
    fi
    apply_overview_binding || {
            echo 'No se pudo aplicar el atajo temporal Super+Tab; se restaurará la sesión.' >&2
        exit 1
    }
    apply_window_switcher_binding || {
        echo 'No se pudo aplicar el atajo opcional del selector de ventanas; se restaurará la sesión.' >&2
        exit 1
    }
    report_capture_binding_conflict
    if [[ "$window_treatment" == 1 ]]; then
        apply_window_treatment || {
            echo 'No se pudo aplicar el tratamiento de ventanas de esta sesión; se aborta el inicio.' >&2
            exit 1
        }
    fi
    printf 'Starting Noctalia %s (%s runtime, %s mode) with native settings under the isolated profile.\n' \
        "$("$runtime_path" --version | sed -n 's/.*v\([0-9][0-9.]*\).*/\1/p' | head -n1)" "$runtime_variant" "$behavior_mode"
    (
        exec 7>&-
        exec 9>&-
        if [[ -n "$ready_fd" ]]; then exec {ready_fd}>&-; fi
        with_xdg
        exec python3 "$repo_dir/scripts/session-guard.py" run "$state_root" "$runtime_path"
    ) >"$log_file" 2>&1 &
    local pid=$!
    if wait_for_noctalia "$pid"; then
        if [[ "$seeded_new_profile" -eq 1 || -f "$state_root/apply-background" ]]; then
            if apply_theme_wallpapers; then
                rm -f -- "$state_root/apply-background"
            else
                echo 'Warning: could not apply the selected background pair.' >&2
            fi
        fi
        if [[ "$behavior_mode" == gaming ]]; then
            # Runtime-only visibility policy: native Settings remains intact
            # and the saved widget state returns when this session exits.
            "$runtime_path" msg desktop-widgets-hide >/dev/null ||
                echo 'Warning: could not hide desktop widgets for gaming mode.' >&2
        fi
        if [[ "$super_launcher" == 1 && ( "$behavior_mode" != gaming || "$super_in_gaming" == 1 ) ]]; then
            apply_super_launcher || echo 'Warning: could not enable the temporary Super launcher.' >&2
        fi
    else
        echo 'Noctalia did not answer its IPC readiness check.' >&2
        return 1
    fi
    if [[ -n "$ready_fd" ]]; then
        # The initiating terminal may have closed while we were starting.
        # SIGPIPE on the receipt must never kill the session supervisor.
        (trap '' PIPE; printf 'ready\n' >&"$ready_fd") 2>/dev/null || true
        exec {ready_fd}>&-
    fi
    local rc=0
    wait "$pid" || rc=$?
    if [[ "$rc" != 0 && "$rc" != 143 ]]; then
        printf 'Noctalia exited with status %s.\n' "$rc" >&2
        return "$rc"
    fi
    printf 'Noctalia exited; restoring the previous shell.\n'
}

theme_cmd() {
    acquire_lock
    resolve_runtime >/dev/null
    if [[ -e "$pid_file" || -e "$record_file" ]]; then
        echo 'Stop the isolated Noctalia session before switching its seed theme.' >&2
        exit 4
    fi
    backup=$(backup_profile)
    atomic_copy "$repo_dir/integrations/noctalia/profiles/after-hours-$theme.toml" "$profile_file"
    printf '%s\n' "$theme" > "$state_root/apply-background"
    printf 'Seed theme switched to %s. Native Settings state was preserved. Backup: %s\n' "$theme" "$backup"
    printf 'Restart the isolated session to apply the seed.\n'
}

export_cmd() {
    acquire_lock
    resolve_runtime >/dev/null
    [[ -d "$config_root" ]] || { echo 'No isolated Noctalia profile exists yet.' >&2; exit 1; }
    with_xdg
    if [[ -n "${export_path:-}" ]]; then
        local tmp="${export_path}.tmp.$$"
        mkdir -p "$(dirname -- "$export_path")"
        "$runtime_path" config export merged --credentials omit > "$tmp"
        chmod 600 "$tmp"
        mv -f -- "$tmp" "$export_path"
        printf '%s\n' "$export_path"
    else
        "$runtime_path" config export merged --credentials omit
    fi
}

case "$command_name" in
    start) start_cmd ;;
    private-alpha)
        runtime_variant=experimental
        window_treatment=1
        [[ "$theme_explicit" -eq 1 ]] || theme=observatory
        start_cmd
        ;;
    stop) session_guard check; stop_noctalia ;;
    restore) restore_all ;;
    recover-stale)
        acquire_lock 5
        if [[ -e "$record_file" ]]; then session_guard recover-stale; else session_guard restore-pending; fi
        ;;
    status) status_cmd ;;
    runtime|runtime-experimental) register_runtime_cmd ;;
    theme) theme_cmd ;;
    backup) mkdir_state; backup_profile ;;
    export) export_cmd ;;
    help) usage ;;
    *) usage >&2; exit 2 ;;
esac
