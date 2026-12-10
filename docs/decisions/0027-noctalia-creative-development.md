# ADR 0027 — Develop three reversible Noctalia creative compositions

Date: 2026-12-10

Status: Accepted for a reversible graphical experiment; not approved as the
default shell.

## Context

The first Noctalia study proved that the official CachyOS 5.6.0 package could
render real bars, docks, widgets, launcher, Settings and control-center
surfaces in an isolated XDG tree. A single native composition was not enough
to make a visual decision, and the previous Quickshell generations remained
visually and technically costly to refine. The owner authorized a deeper
creative pass, provided that the active shell, login configuration and host
packages remain recoverable.

## Alternatives

1. Continue refining the old Quickshell surfaces. This preserves existing
   logic, but keeps the Qt build/runtime warning and requires rebuilding many
   mature shell surfaces before visual refinement can be judged fairly.
2. Use Noctalia's default appearance. This tests the base, but does not
   develop an After Hours identity or provide evidence about our art direction.
3. Keep the existing one-way adapter as the only writer. This preserves
   portable preferences, but prevents honest exploration of native Settings
   and the widget editor.
4. Run three native Noctalia compositions in disposable profiles. This keeps
   the mature runtime while comparing genuinely different structure, density,
   material and wallpaper decisions without promoting any of them.

## Decision

Use alternative 4 for this phase. The three profiles are:

- `after-hours-atelier.toml`: warm dark, top bar, content-sized bottom dock,
  calendar/clock/media desktop widgets.
- `after-hours-tidal.toml`: cool teal/ochre, bottom bar, vertical left dock,
  analogue clock and optional audio-visualizer surface.
- `after-hours-paper.toml`: light paper/ink, compact top bar, content-sized
  dock, digital clock and calendar widgets.

The profiles use Noctalia-native settings as the sole authority inside the
temporary XDG tree. The JSON-to-TOML adapter remains available for the normal
study and import path, but is deliberately not run for `--creative-set`; this
avoids TOML array merging an old bar into a selected composition. The preview
copies original procedural SVG backgrounds and custom palettes into the
repository-backed study, then applies the left/right pair to detected outputs
through Noctalia's real wallpaper IPC.

Official and community plugin sources are explicitly disabled and automatic
plugin updates are set to `none`. No plugin is enabled or executed. Noctalia
5.6 nevertheless creates its own community-palette catalog cache; this is
recorded as a runtime limitation rather than hidden.

After full-resolution review, Paper is the provisional lead because it has the
clearest hierarchy and the least repetitive technical language while retaining
real application icons, a usable bar, a calendar, launcher, audio controls and
native widget editing. It remains experimental and requires owner review.

## Evidence and quality gate

The official CachyOS package was inspected and executed from a temporary
extraction; it was not installed. All three profiles were validated and run in
the live Wayland session after the old Quickshell and Hyprpaper processes were
stopped. Captures include empty desktops, real two-output surfaces, a
synthetic Kitty window, launcher, audio control center, Settings and the widget
editor. The synthetic window contains no private data.

The profiles are `Functional` as real Noctalia configurations and
`Experimental` as After Hours art direction. They are not `Polished` or
`Accepted`: safe IPC tests do not replace physical pointer/keyboard review,
and the owner has not approved a visual direction.

## Reversal

Interrupt `scripts/noctalia-preview.sh`, then run
`scripts/shell-mode.sh quickshell` from this worktree. Verify the Quickshell
and Hyprpaper layers and keep the old shell as recovery. Do not copy any
temporary XDG tree into the user configuration, enable Noctalia at login, or
install the extracted package.
