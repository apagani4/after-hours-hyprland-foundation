# Phase 1 foundation audit

Date: 2026-12-07

## Before

- Hyprland 0.57.2 was running from the generated Lua template.
- Both outputs were at 60 Hz; VRR was false on both.
- DP-1 was at `0x0`; DP-3 at `1920x0`; workspaces 1 and 2 were split across
  the two outputs without an explicit project policy.
- UWSM was installed and already used by Plasma Login Manager.

## Changes applied

The live `~/.config/hypr/hyprland.lua` now explicitly sets the two monitors,
workspace ownership, lock and screenshot bindings, while retaining the
existing terminal, file manager, launcher, audio and media choices.

Backup created before the change:

```text
~/.config/hypr/backups/after-hours-20261207T195654Z/hyprland.lua
SHA-256: 1eba0583d524a6647fc0f8bac5a427e261443062d6aea12e6506371205fe1763
```

Rollback: copy that file back to `~/.config/hypr/hyprland.lua`, validate with
`hyprland --config ~/.config/hypr/hyprland.lua --verify-config`, then run
`hyprctl reload` from the graphical session. The project rollback script is a
separate portable mechanism and was not used for this host backup.

## After: observed results

- DP-1: `1920x1080@74.973`, position `0x0`, `vrr=false`, `vrrCapable=no`.
- DP-3: `1920x1080@143.981`, position `1920x0`, `vrr=false` while windowed,
  `vrrCapable=yes`; configured policy is fullscreen-only.
- Workspaces 1–5 are persistent on DP-3; 6–10 are persistent on DP-1.
- `hyprctl configerrors` is empty.
- Full-screen `grim` capture succeeded at 3840×1080; `wl-copy`/`wl-paste`
  round trip succeeded.
- PipeWire and WirePlumber are active; the default sink and source exist.
- SwayNC and both GTK/Hyprland portal services are active.
- NVIDIA reports RTX 4080 SUPER, driver 620.85.02, 0% utilization at audit
  time, 281 MiB / 16376 MiB memory used.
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
the physical keyboard layout. The current keyboard setting remains `us`.
