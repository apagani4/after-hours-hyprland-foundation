# ADR 0003: shell architecture after executable exploration

**Status:** accepted for the next implementation phase

## Decision

Use Quickshell as the primary shell architecture, with Waybar retained as the
supported fallback and diagnostic surface. Keep UWSM and the existing
independent utilities for notifications, locking, screenshots, portals,
clipboard, audio and media.

## Evidence

- `quickshell 0.3.2-1` is available from the configured official Arch/CachyOS
  repositories. It was not installed because sudo authentication was not
  available during this mission.
- AGS/Astal and Eww were not available as exact packages in the configured
  repositories. AGS would require AUR/source dependencies and a separate GJS,
  GTK, TypeScript/JSX and Astal maintenance surface.
- The installed `qmlscene6` executed a real QtQuick surface over the current
  Hyprland Wayland session. It provided multi-surface composition, controlled
  animation, interactive workspace selection, launcher state and control
  center state in one process.
- QtQuick makes the intended art direction easier to express: scene-like
  composition, transforms, layering, opacity, interpolation and one coherent
  visual token system. GTK remains excellent for conventional controls and
  accessibility, but GTK CSS and a bar-oriented implementation would require
  more external surfaces for this direction.
- Waybar is materially lighter in this local prototype and remains the safer
  fallback. It already provides real workspaces, clock, audio and network
  modules across outputs.

## Measurements

Protocol: one idle animated QtQuick prototype or Waybar process, same logged-in
Wayland session, 12 samples at 0.5 s after a 2 s warm-up. RSS and process CPU
came from `ps`; GPU utilization and VRAM are host-wide NVIDIA samples from
`nvidia-smi`, not per-process attribution.

| Client | Avg RSS | Avg CPU | Host GPU util | Host VRAM used |
| --- | ---: | ---: | ---: | ---: |
| QtQuick prototype | 200339 KiB | 6.68% | 5.9% | 747 MiB |
| Waybar prototype | 56256 KiB | 1.40% | 4.8% | 706 MiB |

These are measurements of `qmlscene6` and Waybar, not Quickshell and not a
claim about gaming performance. The QtQuick prototype deliberately runs one
animated surface and considerably more scene content than the Waybar sample.
No gaming or fullscreen VRR test was performed.

## Alternatives considered

- **Waybar only:** lowest risk and lowest measured overhead, but its bar model
  is a poor foundation for a cohesive artistic shell and control surfaces.
- **AGS v3 + Astal + Gnim:** attractive TypeScript/GTK workflow and service
  libraries, but no official package was available locally and the dependency
  stack is broader for this project.
- **Eww:** flexible isolated widgets, but it adds a separate daemon and glue
  for compositor state without improving the primary composition enough.
- **Low-level shell:** rejected as disproportionate maintenance and security
  work for this phase.
- **Hybrid:** retained as the implementation shape: Quickshell for expressive
  surfaces, independent utilities where they are simpler, Waybar for recovery.

## Consequences

The next phase must pin a Quickshell version, add a minimal dependency check,
provide per-monitor lifecycle handling, test accessibility and keep startup
failure non-fatal. The QtQuick prototype must be ported to Quickshell before
the architecture is treated as production-ready.

## Sources

- https://quickshell.org/about/
- https://github.com/Aylur/ags
- https://aylur.github.io/ags/guide/install.html
- https://github.com/Alexays/Waybar
- https://github.com/elkowar/eww
- https://wiki.hypr.land/0.57.0/configuring/core/
