# ADR 0058 — Responsive compact calendar seed

Status: Functional / Experimental; owner visual and physical acceptance pending.

## Context

The calendar cleanup in ADR 0057 correctly removed repeated clocks and kept all
seven weekday columns visible. It also exposed a second layout boundary: the
native `DesktopCalendarWidget` only fits its content when both `box_width` and
`box_height` are explicit. A width-only value clips the fixed internal grid;
natural width avoids clipping but leaves the Paper and Atelier studies too
large on short logical outputs and lets the reserved dock overlap them.

## Decision

Keep the authored calendar at 280×320 logical pixels on normal outputs. During
the first-run responsive overlay only, use a 260×298 box below 620 logical
pixels of height and place its centre from the reserved bottom dock. The
overlay writes `cy`, `box_width` and `box_height` only when native Settings
has not yet produced a profile state. Existing widget positions and sizes
remain authoritative after the first seed; no watcher or second settings
writer is introduced.

The first-run overlay also avoids defining retired Atelier and Tidal desktop
clocks. It may adjust the authored Atelier media and Tidal visualizer studies,
but it does not retain a hidden duplicate-clock writer outside their
`widget_order`.

The same proportional compact geometry is used for Paper and Atelier. The
generated Viaduct/flagship calendars retain their verified 280×320 composition
and output-local placement. A calendar remains a real native widget, not a
decorative replacement or a screenshot.

## Alternatives considered

- Keep natural width everywhere: safe for columns, but visibly oversized on
  short outputs and prone to dock overlap.
- Set only `box_width`: rejected; the upstream fixed grid clips Saturday.
- Add a polling layout daemon: rejected; it would compete with native widget
  editing and create unnecessary activity.
- Rewrite the calendar widget: rejected; the existing box-fit path already
  provides the required scaling when both dimensions are present.

## Validation

The five-profile isolated matrix passed at 1366×768 with the smaller 280×320
normal seed. Fresh Paper and Atelier
profiles were captured at 960×540 before and after the responsive overlay;
the final captures retain all seven weekday columns and leave a visible gap
above the dock. TOML parsing, shell syntax and repository validation pass.

## Rollback

Revert the responsive seed commit or restore `box_width = 0` and
`box_height = 0` in the two profile seeds. Existing native Settings state is
not rewritten. The previous staged release remains available through
`beta-stage.py rollback`.
