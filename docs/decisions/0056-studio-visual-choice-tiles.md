# ADR 0056 — Studio visual choice tiles

Status: Functional; isolated visual review complete, owner acceptance pending.

## Context

Studio's composition and transaction model were useful, but the appearance
choices were rendered as a plain vertical list of text buttons. At 931×511 the
panel had enough content to show a visual relationship between a choice and
the wallpaper or layout it represents, without turning Studio into a second
Settings application.

## Decision

Replace the text-only choice list with compact, keyboard-focusable clickable
tiles. Palette and wallpaper choices use the verified local wallpaper asset;
layout choices use a small structural diagram derived from their real bar and
dock fields. Each tile has a separate title and `Applied`/`Pending` status,
whole-row pointer/keyboard activation, and a restrained selected border.

The existing palette, wallpaper and layout operations, native Settings
authority, favorites/widgets preservation, transaction journal, Apply,
Discard and Undo are unchanged. The tiles are previews of a choice, not a
claim that the entire desktop has already been applied.

## Alternatives

- Keep text buttons: rejected because they made five materially different
  compositions indistinguishable until selected.
- Use persistent screenshots of complete desktops: rejected because captures
  can be stale, depend on a particular resolution and imply more fidelity than
  the composable operation provides.
- Build a second configuration surface: rejected; the native Settings and
  existing STUDIO transaction path remain authoritative.

## Validation

The isolated Studio fixture was updated to target the Paper tile at its actual
review geometry and passed at 931×511, including pointer selection, Apply,
interrupted recovery, restart, rollback and preference preservation. Full-size
inspection confirmed the tiles remain legible and the footer is not clipped.

## Rollback

Revert the local commit or restore the previous text-button loop in
`theme_picker_panel.luau`. No native Settings data or personal session state
is modified by the visual presentation change.
