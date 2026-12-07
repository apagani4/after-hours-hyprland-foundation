# Phase 1 foundation audit

Date: 2026-12-07

## Scope

The original host audit verified Hyprland 0.57.2, two monitors, an existing
UWSM session and a Lua configuration. Host output names, monitor models,
driver versions and paths are intentionally kept out of this distributable
audit.

## Changes applied

The live configuration was updated with explicit monitor modes, workspace
ownership, lock and screenshot bindings, while retaining the existing
terminal, file manager, launcher, audio and media choices.

The backup was created in a timestamped host-local directory. Its exact path
and checksum are intentionally not stored in the public repository.

Rollback: copy that file back to `~/.config/hypr/hyprland.lua`, validate with
`hyprland --config ~/.config/hypr/hyprland.lua --verify-config`, then run
`hyprctl reload` from the graphical session. The project rollback script is a
separate portable mechanism and was not used for this host backup.

## After: observed results

- Both monitors reported their configured preferred modes.
- VRR was enabled only through the local policy for the capable primary output;
  the non-capable output remained disabled.
- Workspaces were assigned persistently per output.
- `hyprctl configerrors` is empty.
- Full-screen `grim` capture succeeded at 3840×1080; `wl-copy`/`wl-paste`
  round trip succeeded.
- PipeWire and WirePlumber are active; the default sink and source exist.
- SwayNC and both GTK/Hyprland portal services are active.
- The graphics stack was left unchanged and responded normally during the
  audit.
- No warning/alert entries were found for `wayland-wm@hyprland.desktop`.
- `eac-status` was not rerun because it requires root and this SSH session has
  no non-interactive sudo authorization. The pre-existing passing state was
  not modified.

## Baseline and limitations

This is a functional health baseline, not a performance benchmark. No FPS,
frame-time, power, idle-RAM, or animation-latency claim is made. A later
benchmark should compare Waybar and Quickshell with the same workload and
record compositor, GPU, memory and frame-time data.

Still to verify interactively on the physical desktop: microphone capture,
screen-share selection from an application, lock/unlock, fullscreen VRR, and
the physical keyboard layout.
