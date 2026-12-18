# ADR 0078 — Fullscreen launcher layer promotion

Status: Experimental; native and nested tests passed, physical owner review pending.

## Context

The 0011 dock reveal intentionally suppressed the auto-hide dock whenever a
foreign toplevel or the active workspace was fullscreen. That protected
fullscreen playback and games from unsolicited shell surfaces, but it also
blocked a direct Super tap from revealing the launcher journey the owner
requested. Persistent `dock-show`, `dock-hide`, and `dock-toggle` IPC would
change visibility state outside that journey and could leave the dock shown
on other outputs.

## Decision

Keep patch 0011 unchanged and append patch 0016 to the numbered Noctalia v5.6.0
series. When the native launcher opens, the existing panel-open callback passes
its attached output to the dock and bar. Only on that output, the auto-hide
dock is revealed, and the dock plus bar are temporarily promoted to the
Overlay layer when either a foreign toplevel or active workspace is truly
fullscreen. No `reserve_space` setting changes. Closing the launcher clears
the output ownership and returns the surfaces to their configured layer and
visibility policy.

The scope is the native launcher lifecycle, so chords do not enter this path.
The existing `--no-super-in-gaming` preference remains authoritative. Opening
an overlay may require compositing and interrupt direct scanout or VRR while it
is visible; no claim is made about unchanged physical frametimes.

## Alternatives

- Keep 0011's fullscreen guard: rejected because it makes voluntary launcher
  reveal unavailable in the reported fullscreen use case.
- Toggle dock visibility through IPC: rejected because the override can outlive
  the focused output and launcher lifecycle.
- Promote every output globally: rejected because fullscreen and pointer focus
  are per-output and must remain independent.
- Patch launcher behavior or Hyprland C++: rejected because the existing
  PanelManager callback and layer surfaces already expose the necessary
  per-output lifetime.

## Validation

The patch replayed cleanly from upstream `a5444b9`. The native suite passed
207/207. The staged nested Wayland fixture passed one output and two
independent fullscreen outputs, including exact dock/bar layer restoration,
unchanged reserved geometry, second-Super/Escape, chords, and the Gaming
`--no-super-in-gaming` opt-out. The staged Xwayland fixture passed fullscreen,
launcher/Overview, focus return and an XTest click against the verified nested
Xwayland display. No physical frametime/VRR measurement was made. The change
remains Experimental until owner testing confirms physical fullscreen,
focus and close behavior.

## Rollback

Revert patch 0016 from the numbered patch series and rebuild from the preserved
15-patch source identity. The previous 15-patch runtime remains intact and
registered for rollback; do not overwrite or delete it.
