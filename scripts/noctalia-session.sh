#!/usr/bin/env bash
set -euo pipefail

# Reversible, persistent-but-isolated Noctalia session for After Hours.
# It owns only the explicitly detected After Hours/Noctalia processes and
# records enough state to restore the previous shell on exit or failure.

usage() {
    cat <<'EOF'
Usage: noctalia-session.sh <command> [options]

Commands:
  start [--theme NAME]     start the isolated Noctalia session in the foreground
  stop                     stop only the recorded temporary Noctalia process
  restore                  stop Noctalia and restore the shell/services detected before start
  status                   show runtime, ownership and process state
  runtime PATH             validate and remember an approved runtime path
  theme NAME               switch the seed theme, preserving native Settings state
  backup                   make a timestamped backup of the isolated profile
  export [--output PATH]   export merged Noctalia settings without credentials

Options:
  --theme NAME             atelier, tidal, paper or observatory (start defaults to paper)
  --window-treatment       apply the reversible flagship window appearance during start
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
  $0 start --theme observatory
EOF
}

repo_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
home_dir=${HOME:?HOME must be set for the isolated session}
state_root=${AFTER_HOURS_NOCTALIA_HOME:-${XDG_STATE_HOME:-$home_dir/.local/state}/after-hours/noctalia-foundation}
config_root="$state_root/config/noctalia"
state_home="$state_root/state"
data_home="$state_root/data"
cache_home="$state_root/cache"
record_file="$state_root/session-state.env"
pid_file="$state_root/noctalia.pid"
log_file="$state_root/noctalia.log"
profile_file="$config_root/90-after-hours-profile.toml"
overlay_file="$config_root/95-after-hours-foundation.toml"
runtime_file="$state_root/runtime.path"
lock_file="$state_root/session.lock"
window_record_file="$state_root/window-treatment.env"
export_path=
window_treatment=0

runtime_path=${NOCTALIA_BIN:-}
theme=paper
command_name=${1:-status}
shift || true

if [[ "$command_name" == runtime ]]; then
    [[ $# -eq 1 ]] || { usage >&2; exit 2; }
    runtime_path=$1
    set --
fi

while [[ $# -gt 0 ]]; do
    case "$1" in
        --theme)
            [[ $# -ge 2 ]] || { usage >&2; exit 2; }
            theme=$2
            shift 2
            ;;
        --window-treatment)
            window_treatment=1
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
        atelier|tidal|paper|observatory)
            [[ "$command_name" == theme ]] || { usage >&2; exit 2; }
            theme=$1
            shift
            ;;
        --help|-h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

case "$theme" in
    atelier|tidal|paper|observatory) ;;
    *) echo "Unknown theme: $theme (use atelier, tidal, paper or observatory)." >&2; exit 2 ;;
esac

mkdir_state() {
    mkdir -p "$config_root" "$state_home" "$data_home" "$cache_home" "$state_root/backups"
}

acquire_lock() {
    mkdir_state
    exec 9>"$lock_file"
    flock -n 9 || { echo "Another Noctalia session operation is active: $state_root" >&2; exit 4; }
}

resolve_runtime() {
    if [[ -z "$runtime_path" && -f "$runtime_file" ]]; then
        runtime_path=$(sed -n '1p' "$runtime_file")
    fi
    if [[ -z "$runtime_path" ]]; then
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
    local version
    version=$($runtime_path --version 2>/dev/null | sed -n 's/.*v\([0-9][0-9.]*\).*/\1/p' | head -n1 || true)
    [[ -n "$version" ]] || { echo "Could not read Noctalia version from $runtime_path." >&2; exit 3; }
    case "$version" in
        5.6.*) ;;
        *)
            echo "Unsupported Noctalia runtime $version; this integration was validated on 5.6.x." >&2
            echo "Use an explicitly validated runtime or update the profile decision first." >&2
            exit 3
            ;;
    esac
    local runtime_prefix
    runtime_prefix=$(CDPATH= cd -- "$(dirname -- "$runtime_path")/.." && pwd)
    [[ -d "$runtime_prefix/share/noctalia/assets" ]] || {
        echo "Noctalia resources are missing beside $runtime_path: $runtime_prefix/share/noctalia/assets" >&2
        echo 'Register an extracted package root that preserves /usr/share/noctalia.' >&2
        exit 3
    }
    [[ -r "$runtime_prefix/share/noctalia/assets/translations/en.json" ]] || {
        echo "Noctalia resource validation failed: English translations are missing beside $runtime_path." >&2
        exit 3
    }
    printf '%s\n' "$version"
}

with_xdg() {
    export NOCTALIA_CONFIG_HOME="$config_root/.."
    export NOCTALIA_STATE_HOME="$state_home"
    export NOCTALIA_DATA_HOME="$data_home"
    export NOCTALIA_CACHE_HOME="$cache_home"
    export XDG_CONFIG_HOME="$config_root/.."
    export XDG_STATE_HOME="$state_home"
    export XDG_DATA_HOME="$data_home"
    export XDG_CACHE_HOME="$cache_home"
    export XDG_DATA_DIRS="$(dirname -- "$(dirname -- "$runtime_path")")/share:/usr/local/share:/usr/share"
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

hypr_gradient_lua() {
    local value=$1 first second third rgb second_rgb
    read -r first second third <<< "$value"
    [[ "$first" =~ ^[0-9a-fA-F]{8}$ ]] || return 1
    rgb="${first:2:6}${first:0:2}"
    if [[ "$third" =~ ^-?[0-9]+deg$ && "$second" =~ ^[0-9a-fA-F]{8}$ ]]; then
        second_rgb="${second:2:6}${second:0:2}"
        printf '{ colors = { "rgba(%s)", "rgba(%s)" }, angle = %s }' "$rgb" "$second_rgb" "${third%deg}"
        return 0
    fi
    printf '"rgba(%s)"' "$rgb"
}

record_window_treatment() {
    local border active inactive rounding shadow_enabled shadow_range shadow_power
    border=$(hyprctl getoption general:border_size -j | jq -er '.int') || return 1
    active=$(hyprctl getoption general:col.active_border -j | jq -er '.gradient') || return 1
    inactive=$(hyprctl getoption general:col.inactive_border -j | jq -er '.gradient') || return 1
    rounding=$(hyprctl getoption decoration:rounding -j | jq -er '.int') || return 1
    shadow_enabled=$(hyprctl getoption decoration:shadow:enabled -j | jq -er '.bool') || return 1
    shadow_range=$(hyprctl getoption decoration:shadow:range -j | jq -er '.int') || return 1
    shadow_power=$(hyprctl getoption decoration:shadow:render_power -j | jq -er '.int') || return 1
    {
        printf 'border_size=%s\n' "$border"
        printf 'active_border=%s\n' "$active"
        printf 'inactive_border=%s\n' "$inactive"
        printf 'rounding=%s\n' "$rounding"
        printf 'shadow_enabled=%s\n' "$shadow_enabled"
        printf 'shadow_range=%s\n' "$shadow_range"
        printf 'shadow_power=%s\n' "$shadow_power"
    } > "${window_record_file}.tmp.$$"
    chmod 600 "${window_record_file}.tmp.$$"
    mv -f -- "${window_record_file}.tmp.$$" "$window_record_file"
}

apply_window_treatment() {
    local lua
    if [[ -e "$window_record_file" ]]; then
        # A terminated session may leave only the recovery record behind.
        # Restore it before recording a fresh baseline; never stack temporary
        # treatments on top of one another.
        restore_window_treatment || return 1
    fi
    record_window_treatment || {
        echo 'Could not record the current Hyprland window appearance.' >&2
        return 1
    }
    lua='hl.config({ general = { border_size = 1, col = { active_border = "rgba(e7b86aff)", inactive_border = "rgba(41445e99)" } }, decoration = { rounding = 14, shadow = { enabled = true, range = 10, render_power = 2 } } })'
    if ! hyprctl eval "$lua" >/dev/null; then
        restore_window_treatment || true
        return 1
    fi
    printf 'Applied temporary flagship window treatment; it will be restored on exit.\n'
}

restore_window_treatment() {
    local border active inactive rounding shadow_enabled shadow_range shadow_power key value lua
    [[ -f "$window_record_file" ]] || return 0
    border= active= inactive= rounding= shadow_enabled= shadow_range= shadow_power=
    while IFS='=' read -r key value; do
        case "$key" in
            border_size) border=$value ;;
            active_border) active=$value ;;
            inactive_border) inactive=$value ;;
            rounding) rounding=$value ;;
            shadow_enabled) shadow_enabled=$value ;;
            shadow_range) shadow_range=$value ;;
            shadow_power) shadow_power=$value ;;
        esac
    done < "$window_record_file"
    [[ "$border" =~ ^[0-9]+$ && "$rounding" =~ ^[0-9]+$ && "$shadow_range" =~ ^[0-9]+$ && "$shadow_power" =~ ^[0-9]+$ ]] || return 1
    [[ "$shadow_enabled" == true || "$shadow_enabled" == false ]] || return 1
    local active_lua inactive_lua
    active_lua=$(hypr_gradient_lua "$active") || return 1
    inactive_lua=$(hypr_gradient_lua "$inactive") || return 1
    lua="hl.config({ general = { border_size = $border, col = { active_border = $active_lua, inactive_border = $inactive_lua } }, decoration = { rounding = $rounding, shadow = { enabled = $shadow_enabled, range = $shadow_range, render_power = $shadow_power } } })"
    if hyprctl eval "$lua" >/dev/null; then
        rm -f -- "$window_record_file"
        printf 'Restored the previous Hyprland window treatment.\n'
        return 0
    fi
    echo 'Could not restore the previous Hyprland window treatment.' >&2
    return 1
}

backup_profile() {
    mkdir_state
    local stamp destination
    stamp=$(date -u +%Y%m%dT%H%M%SZ)
    destination="$state_root/backups/$stamp"
    mkdir -p "$destination"
    if [[ -d "$config_root" ]]; then cp -a -- "$config_root" "$destination/config"; fi
    if [[ -d "$state_home" ]]; then cp -a -- "$state_home" "$destination/state"; fi
    printf '%s\n' "$destination"
}

ensure_seed() {
    mkdir_state
    if [[ ! -f "$profile_file" ]]; then
        atomic_copy "$repo_dir/integrations/noctalia/profiles/after-hours-$theme.toml" "$profile_file"
        printf 'Seeded isolated Noctalia profile: %s\n' "$theme"
    else
        printf 'Preserving existing native profile and Settings state. Use %s theme NAME to switch it.\n' "$0"
    fi
    mkdir -p "$config_root/palettes"
    for palette in "$repo_dir"/integrations/noctalia/palettes/*.json; do
        atomic_copy "$palette" "$config_root/palettes/$(basename -- "$palette")"
    done
}

generate_overlay() {
    local plugin_root="$repo_dir/integrations/noctalia/plugins"
    local monitors_json monitor_count index name x y calendar_output calendar_width
    [[ -d "$plugin_root/ambient-instrument" ]] || { echo "Original plugin is missing: $plugin_root/ambient-instrument" >&2; exit 1; }
    command -v jq >/dev/null 2>&1 || { echo "jq is required to place the local widget." >&2; exit 1; }
    monitors_json=$(hyprctl monitors -j 2>/dev/null || printf '[]')
    monitor_count=$(jq 'length' <<<"$monitors_json")
    [[ "$monitor_count" -gt 0 ]] || { echo "No active monitors detected." >&2; exit 1; }

    {
        printf '# Generated outside the repository for this experimental session.\n'
        printf '[plugins]\n'
        printf 'enabled = ["after-hours/ambient-instrument"]\n\n'
        printf '[[plugins.source]]\n'
        printf 'name = "after-hours-local"\nkind = "path"\nlocation = %s\nenabled = true\n\n' "$(toml_quote "$plugin_root")"
        printf '[plugin_settings."after-hours/ambient-instrument"]\n'
        printf 'asset_root = %s\n\n' "$(toml_quote "$repo_dir/assets/backgrounds/noctalia-creative")"
        printf '[notification]\n'
        printf 'enable_daemon = true\n\n'
        printf '[desktop_widgets]\n'
        printf 'enabled = true\n'
        printf 'schema_version = 2\n'
        printf 'widget_order = ['
        for index in $(seq 0 $((monitor_count - 1))); do
            [[ "$index" -gt 0 ]] && printf ', '
            printf '"after_hours_scene_%s"' "$index"
        done
        printf ', "flagship_calendar"]\n\n'
        calendar_output=$(jq -r '.[-1].name' <<<"$monitors_json")
        calendar_width=$(jq -r '.[-1].width' <<<"$monitors_json")
        printf '[desktop_widgets.widget.flagship_calendar]\n'
        printf 'type = "calendar"\noutput = %s\ncx = %s\ncy = 420\nbox_width = 320\nbox_height = 0\nrotation = 0\n\n' "$(toml_quote "$calendar_output")" "$((calendar_width - 190))"
        printf '[desktop_widgets.widget.flagship_calendar.settings]\n'
        printf 'show_events = false\nshow_week_numbers = false\nshow_events_location = false\nbackground = true\nbackground_color = "surface_container"\nbackground_opacity = 0.62\nbackground_radius = 18.0\nbackground_padding = 16.0\nfont_family = "Fira Sans"\n\n'
        for index in $(seq 0 $((monitor_count - 1))); do
            name=$(jq -r ".[$index].name" <<<"$monitors_json")
            # cx/cy are output-local in the desktop-widget state. Keeping the
            # placement relative to each output makes reconnects and one-screen
            # sessions portable; the connector is local runtime state only.
            x=$(jq -r ".[$index].width / 2" <<<"$monitors_json")
            y=$(jq -r ".[$index].y + (.[$index].height * 0.31)" <<<"$monitors_json")
            printf '[desktop_widgets.widget.after_hours_scene_%s]\n' "$index"
            printf 'type = "after-hours/ambient-instrument:scene"\n'
            printf 'output = %s\n' "$(toml_quote "$name")"
            printf 'cx = %s\ncy = %s\nbox_width = 680\nbox_height = 250\nrotation = 0\n\n' "$x" "$y"
            printf '[desktop_widgets.widget.after_hours_scene_%s.settings]\n' "$index"
            # Observatory gives media a dedicated attached ribbon. Keeping the
            # ambient scene quiet by default avoids duplicating the same track
            # in two simultaneous surfaces; native Settings can opt media back
            # into the desktop scene when that composition is desired.
            printf 'show_seconds = false\nshow_media = false\n\n'
        done
    } > "${overlay_file}.tmp.$$"
    chmod 600 "${overlay_file}.tmp.$$"
    mv -f -- "${overlay_file}.tmp.$$" "$overlay_file"
}

read_record() {
    old_quickshell=0
    old_waybar=0
    old_hyprpaper=0
    old_hyprpaper_pid=
    old_swaync=0
    [[ -f "$record_file" ]] || return 0
    # This file is generated internally with numeric values only.
    while IFS='=' read -r key value; do
        case "$key" in
            old_quickshell|old_waybar|old_hyprpaper|old_swaync)
                [[ "$value" == 1 ]] && printf -v "$key" '%s' 1 ;;
            old_hyprpaper_pid)
                [[ "$value" =~ ^[0-9]+$ ]] && old_hyprpaper_pid=$value ;;
        esac
    done < "$record_file"
}

record_process_ownership() {
    old_quickshell=0
    old_waybar=0
    old_hyprpaper=0
    old_hyprpaper_pid=
    old_swaync=0
    if pgrep -af -- "$repo_dir/components/quickshell" >/dev/null 2>&1; then old_quickshell=1; fi
    if pgrep -x waybar >/dev/null 2>&1; then old_waybar=1; fi
    if pgrep -x hyprpaper >/dev/null 2>&1; then
        old_hyprpaper=1
        old_hyprpaper_pid=$(pgrep -x hyprpaper | head -n1)
    fi
    if systemctl --user is-active --quiet swaync.service 2>/dev/null; then old_swaync=1; fi
    {
        printf 'old_quickshell=%s\n' "$old_quickshell"
        printf 'old_waybar=%s\n' "$old_waybar"
        printf 'old_hyprpaper=%s\n' "$old_hyprpaper"
        printf 'old_hyprpaper_pid=%s\n' "$old_hyprpaper_pid"
        printf 'old_swaync=%s\n' "$old_swaync"
    } > "$record_file"
    chmod 600 "$record_file"
}

stop_owned_shell() {
    "$repo_dir/scripts/shell-mode.sh" stop >/dev/null 2>&1 || true
    if [[ "${old_hyprpaper:-0}" == 1 ]]; then
        systemctl --user stop after-hours-hyprpaper.service >/dev/null 2>&1 || true
        if [[ "${old_hyprpaper_pid:-}" =~ ^[0-9]+$ ]]; then
            kill "$old_hyprpaper_pid" 2>/dev/null || true
        fi
    fi
    if [[ "${old_swaync:-0}" == 1 ]]; then
        systemctl --user stop swaync.service >/dev/null 2>&1 || true
    fi
}

restore_owned_shell() {
    local recovery_log="$state_root/recovery.log"

    # fd 9 contains the session lock. Do not leak it into a long-lived
    # recovery process, otherwise later export/theme operations stay locked.
    launch_detached() {
        local log=$1
        shift
        setsid -f bash -c 'exec 9>&-; exec "$@"' _ "$@" >>"$log" 2>&1 < /dev/null
    }

    if [[ "${old_swaync:-0}" == 1 ]]; then
        systemctl --user start swaync.service >/dev/null 2>&1 || true
    fi
    if [[ "${old_quickshell:-0}" == 1 ]]; then
        launch_detached "$recovery_log" "$repo_dir/scripts/shell-mode.sh" quickshell
    elif [[ "${old_waybar:-0}" == 1 ]]; then
        launch_detached "$recovery_log" "$repo_dir/scripts/shell-mode.sh" waybar
    elif [[ "${old_hyprpaper:-0}" == 1 ]]; then
        launch_detached env AFTER_HOURS_ASSET_ROOT="$repo_dir/assets/backgrounds" \
            "$repo_dir/scripts/background.sh" start
    fi
    rm -f -- "$record_file" "$pid_file"
}

stop_noctalia() {
    local pid=
    [[ -f "$pid_file" ]] && pid=$(cat "$pid_file" 2>/dev/null || true)
    if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
        for _ in {1..30}; do
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.1
        done
        kill -KILL "$pid" 2>/dev/null || true
    fi
    rm -f -- "$pid_file"
}

cleanup_session() {
    # A single cleanup path avoids restoring twice when Ctrl-C delivers both
    # INT and the shell's EXIT trap. The recovery commands are deliberately
    # idempotent, but the guard keeps the ownership record deterministic.
    trap - EXIT INT TERM
    stop_noctalia
    read_record
    restore_window_treatment || true
    restore_owned_shell
}

wait_for_noctalia() {
    for _ in {1..30}; do
        "$runtime_path" msg status >/dev/null 2>&1 && return 0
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
        if [[ "$theme" == observatory ]]; then
            if [[ "$monitor_count" -eq 1 ]]; then
                path="$background_dir/observatory-single.jpg"
            elif [[ "$index" -eq 0 ]]; then
                path="$background_dir/observatory-left.jpg"
            else
                path="$background_dir/observatory-right.jpg"
            fi
        elif [[ "$monitor_count" -eq 1 || "$index" -eq 0 ]]; then
            path="$background_dir/${theme}-left.svg"
        else
            path="$background_dir/${theme}-right.svg"
        fi
        "$runtime_path" msg wallpaper-set "$name" "$path" >/dev/null
    done
    printf 'Applied %s background to %s output(s).\n' "$theme" "$monitor_count"
}

restore_all() {
    read_record
    stop_noctalia
    restore_window_treatment || true
    restore_owned_shell
    rmdir "$state_root" 2>/dev/null || true
    printf 'Previous shell ownership restored where it was detected.\n'
}

status_cmd() {
    printf 'State root: %s\n' "$state_root"
    if [[ -f "$runtime_file" ]]; then printf 'Registered runtime: %s\n' "$(sed -n '1p' "$runtime_file")"; else printf 'Registered runtime: none\n'; fi
    if [[ -f "$profile_file" ]]; then printf 'Seed profile: %s\n' "$(sed -n 's/^custom_palette = "\([^"]*\)"/\1/p' "$profile_file" | head -n1)"; else printf 'Seed profile: absent\n'; fi
    if [[ -f "$pid_file" ]]; then printf 'Recorded Noctalia PID: %s\n' "$(cat "$pid_file")"; else printf 'Recorded Noctalia PID: none\n'; fi
    pgrep -a -x noctalia || true
    pgrep -a -x qs || true
    pgrep -a -x swaync || true
    pgrep -a -x hyprpaper || true
}

runtime_cmd() {
    acquire_lock
    resolve_runtime >/dev/null
    mkdir_state
    atomic_copy <(printf '%s\n' "$runtime_path") "$runtime_file"
    chmod 600 "$runtime_file"
    printf 'Registered Noctalia %s at %s\n' "$($runtime_path --version | sed -n 's/.*v\([0-9][0-9.]*\).*/\1/p' | head -n1)" "$runtime_path"
}

start_cmd() {
    [[ -n "${WAYLAND_DISPLAY:-}" ]] || { echo 'start requires an existing Wayland session.' >&2; exit 5; }
    resolve_runtime >/dev/null
    acquire_lock
    if pgrep -x noctalia >/dev/null 2>&1; then echo 'A Noctalia instance is already active.' >&2; exit 4; fi
    if [[ -f "$pid_file" ]]; then echo "A previous session record exists; run '$0 restore' first." >&2; exit 4; fi
    ensure_seed
    generate_overlay
    with_xdg
    "$runtime_path" config validate "$NOCTALIA_CONFIG_HOME/noctalia" >/dev/null
    record_process_ownership
    trap cleanup_session EXIT INT TERM
    stop_owned_shell
    if [[ "$window_treatment" == 1 ]]; then
        apply_window_treatment || {
            echo 'The flagship window treatment could not be applied; aborting the visual session.' >&2
            cleanup_session
            exit 1
        }
    fi
    printf 'Starting Noctalia %s with native settings under the isolated profile.\n' "$($runtime_path --version | sed -n 's/.*v\([0-9][0-9.]*\).*/\1/p' | head -n1)"
    "$runtime_path" >"$log_file" 2>&1 &
    local pid=$!
    printf '%s\n' "$pid" > "$pid_file"
    if wait_for_noctalia; then
        apply_theme_wallpapers || echo 'Warning: could not apply the selected background pair.' >&2
    else
        echo 'Noctalia did not answer its IPC readiness check.' >&2
    fi
    wait "$pid" || true
    printf 'Noctalia exited; restoring the previous shell.\n'
}

theme_cmd() {
    acquire_lock
    resolve_runtime >/dev/null
    if pgrep -x noctalia >/dev/null 2>&1; then
        echo 'Stop the isolated Noctalia session before switching its seed theme.' >&2
        exit 4
    fi
    backup=$(backup_profile)
    atomic_copy "$repo_dir/integrations/noctalia/profiles/after-hours-$theme.toml" "$profile_file"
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
    stop) stop_noctalia ;;
    restore) restore_all ;;
    status) status_cmd ;;
    runtime) runtime_cmd ;;
    theme) theme_cmd ;;
    backup) mkdir_state; backup_profile ;;
    export) export_cmd ;;
    help) usage ;;
    *) usage >&2; exit 2 ;;
esac
