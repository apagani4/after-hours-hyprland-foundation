# ADR 0006 — Treat the shell as a whole-desktop composition

Status: implemented as a reversible Phase 04 hypothesis

## Context

The Phase 03 Ledger shell was technically functional but visually weak as a
desktop: the band was too thin, its labels had too little hierarchy, the
control surface looked like a stock prototype, and the panel did not reserve
horizontal space because its `PanelWindow` anchors were incomplete. The
previous phase also dimmed too much of the unfocused desktop and exposed a
default blue control accent.

## Decision

Keep Quickshell as the primary shell and Waybar as fallback, but recompose the
desktop around a 72 px editorial band and a focused-monitor sheet model:

- the bar uses an open line, a coral vertical registration mark, larger
  workspace numerals and a restrained information sequence;
- launcher and control room belong to the focused monitor only;
- the panel uses top, left and right anchors and an 82 px exclusive zone so
  tiled windows begin below it;
- window borders, Kitty and SwayNC share the same warm material vocabulary;
- only the focused monitor is dimmed, with a 34% overlay;
- Kitty, SwayNC and Fastfetch profiles remain optional portable files and are
  installed independently through `--desktop`;
- GTK/Qt global themes are not modified, preserving GNOME and KDE behavior.

This is a selected implementation hypothesis, not an approved final identity.
The owner document remains the source of artistic principles, while this ADR
records an agent decision and its evidence.

## Alternatives considered

- Keep the Phase 03 bar: rejected because the hierarchy, presence and panel
  reservation were insufficient.
- Add more repeated cards, glow and blur: rejected because they would increase
  decorative density without improving the information model.
- Put launcher/control on both monitors: rejected because it duplicates state
  and weakens focus.
- Change global GTK/Qt themes: rejected because it would couple unrelated
  desktop environments and complicate distribution.
- Replace SwayNC or Kitty with custom daemons: rejected for this phase because
  the existing tools already provide the required real functionality.

## Consequences

The shell is more legible and windows no longer occupy the reserved panel area.
The current Quickshell process costs more memory than Waybar, so Waybar remains
the recovery path. The local Quickshell package also reports a Qt build/runtime
minor-version mismatch; no downgrade or partial system upgrade was attempted.
