# Phase 2 — architecture and visual exploration

## Scope

This phase compares the available shell paths and provides three executable
QtQuick visual directions without replacing the active Hyprland configuration.

## Local availability

- Hyprland: 0.57.2, active through UWSM.
- Waybar: 0.16.0-3.1, installed and used as the functional reference.
- Qt: 6.12.1; `qt6-base` and `qt6-declarative` installed; `qmlscene6`
  executed successfully over `wayland-1`.
- Quickshell: 0.3.2-1 available from the configured official repositories,
  not installed because sudo required an interactive password.
- AGS/Astal and Eww: no exact package candidate in the configured repositories;
  no AUR or source build was installed in this phase.

## Prototypes

The Waybar reference remains at `prototypes/waybar/`. The isolated QtQuick
prototype is at `prototypes/qtquick/after-hours.qml` and includes workspaces,
clock, media, audio, network, system, control center, launcher state, window
styling and controlled ambient motion. Directions switch with A, B and C.

The prototype ran as a normal Wayland window on the current session and was
captured with `grim` at 3840×1080. The captures are intentionally stored in
`/tmp` and are not distributable repository assets.

## Visual proposals

- **A — Cinematic:** plum/aubergine glass, warm coral and gold light leaks,
  larger negative space and a nocturnal study composition.
- **B — Counterpoint:** rose-led accents, editorial title rhythm and a diagonal
  poster block to create movement without a dashboard grid.
- **C — Underground:** near-black surfaces, coral print block and violet mark,
  with restrained controls and a more urban/engraved tone.

The strongest continuation is B's editorial rhythm with A's depth and C's
restraint; this remains a design hypothesis for review, not a closed decision.

## Limitations

The QtQuick run is an approximation, not a Quickshell run. It does not yet
provide layer-shell anchoring, live Hyprland service bindings, per-monitor
instances, actual media/network values, notifications, or accessibility
review. Host-wide NVIDIA counters cannot attribute GPU memory or utilization
to an individual client.
