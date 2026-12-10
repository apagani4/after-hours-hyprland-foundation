# Decision 0032 — Refine the isolated Noctalia desktop experience

## Context

The persistent Noctalia 5.6 foundation can now be executed and observed on a
real two-output Wayland session. The next useful work was visual and
integrative rather than another shell migration: the Observatory composition,
the appearance picker and the original MPRIS widget needed real execution,
clearer states and a safer idle path.

## Decision

Keep Noctalia as an isolated experimental runtime and refine the existing
After Hours contributions around three boundaries:

1. Native Noctalia remains authoritative for Settings, widget placement,
   favorites and layout inside the experimental XDG tree.
2. `ambient-instrument` owns only its local desktop composition and reads the
   native MPRIS model. It does not start a second media service or download
   artwork.
3. The appearance panel owns only wallpaper, mode and custom palette. It uses
   a fixed repository-owned theme table, direct argument arrays and a bounded
   rollback path when a later operation fails.

The Observatory profile uses a compact floating bar with a 44 logical-pixel
thickness, content-sized spacing and no shadow. All profiles reference the
plugin bar entry by its fully-qualified ID so the real runtime does not drop
the palette control as an unknown widget.

The media widget opts into second ticks only when seconds are enabled and is
hidden by default when no player exists. Plugin API 55 is required for the
ring progress marker used by the current composition.

## Alternatives considered

- Continue changing only TOML: rejected because the selector and MPRIS
  composition required stateful behavior and real plugin code.
- Replace Noctalia with the historical Quickshell shell: rejected for this
  intervention; it would reopen the already-documented Qt/runtime issue and
  would not improve the current visual feedback loop.
- Fork the Noctalia runtime: rejected; the observed goals fit native settings
  plus a small local plugin, with lower synchronization and licensing cost.

## Consequences

The current result is more legible and more honest about empty media state,
but it remains an experimental After Hours composition rather than an accepted
visual identity. The runtime remains architecture-specific to the approved
CachyOS `x86_64_v4` package and is not a distributable binary.

Hyprland 0.57.2 rejected the legacy `hyprctl keyword` route for this Lua
configuration. A temporary appearance-only test used the supported
`hyprctl eval 'hl.config(...)'` form and restored the original border and
rounding values; no persistent compositor configuration was changed.

## Validation and rollback

The session was started in the foreground with the registered runtime,
restarted after the plugin correction, and stopped with Ctrl-C. The selector
was opened through the real panel and its bounded apply path was exercised for
Paper and Observatory. MPRIS playing, paused, changed-track and idle states
were exercised with the local fixture. Synthetic Kitty windows reached
fullscreen on both outputs simultaneously and returned to normal state.

Physical pointer and keyboard acceptance remains open because no safe input
injection utility is available in the session. Noctalia was not enabled at
login and the historical shell/SwayNC recovery path remains the rollback.

## Status

`Functional / Experimental`: runtime, bar, selector and media widget have
real-session evidence. The visual direction is not `Accepted`; owner review,
physical input acceptance and real gaming measurements remain pending.
