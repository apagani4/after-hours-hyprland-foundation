# ADR 0054 — Visual cohesion and everyday polish

Status: Functional; isolated visual review complete, owner acceptance pending.

## Context

The beta candidate was usable, but its first-run Viaduct composition left too
much visual weight in the calendar and presented the utility controls as a
row of unrelated modules. Studio's preview also showed only abstract swatches
and a small layout diagram, so it did not communicate the relationship between
palette, wallpaper and bar/dock composition clearly at 931×511.

The objective of this checkpoint is a focused visual-polish pass, not another
shell architecture or a new preference writer. The five appearances and
native Noctalia Settings remain the authorities for their existing concerns.

## Decision

- Seed a more compact first-run calendar for Viaduct and the other generated
  flagship widget state. Use the existing native widget state and keep its
  output-local placement hardware-neutral. A user-edited widget configuration
  is never overwritten.
- For Atelier and Tidal, derive first-run clock/media/visualizer positions
  from the detected logical output. The old authored coordinates could clip
  at 1366×768; the adaptive overlay only applies before native Settings has
  written state, so later user positions remain authoritative.
- Give Viaduct's system controls one intentional group with a shared material
  and visible members at rest. Keep the group non-accordion so notifications,
  volume, control center and theme access remain discoverable without a hover
  gesture. The media group retains its contextual panel behavior.
- Make Studio's right-hand review area a composition sheet: show a real
  wallpaper sample when available, larger palette swatches, an explicit bar
  and dock diagram, and separate Applied, Draft and No draft selected states.
  The labels describe the scope of each operation; applying a palette or
  layout still does not replace favorites or widgets.
- Start the five profiles in native Basic Settings mode unless the user has
  an explicit saved override. Advanced Settings remains available and
  authoritative.
- Keep Ambient Instrument's native compact/expanded/idle behavior unchanged;
  this checkpoint only verifies that the surrounding composition remains
  coherent after the profile changes.

## Alternatives considered

- A new global theme or a sixth appearance was rejected: the problem was
  composition and hierarchy in the existing everyday path, not a missing
  palette.
- An accordion system group was rejected for the everyday default: it hid
  important controls and left the bar visually empty in the resting capture.
- A second Studio configuration store was rejected: it would compete with
  native Settings and make rollback ambiguous.
- A new runtime patch was rejected: the current Noctalia APIs and profile
  configuration were sufficient for this targeted improvement.

## Validation and rollback

The isolated nested review passed the everyday Guide/launcher/applications/
Settings/Studio/Overview fixture, the Studio 931×511 draft/apply/interrupted
recovery fixture, the Ambient Instrument expanded/compact/idle fixture and
the Basic/Advanced Settings fixture with persistence. A five-profile matrix
at 1366×768 passed after the adaptive placement fix; full-resolution review
showed the Atelier clock and Tidal analog clock no longer clipped. TOML
parsing, shell syntax, repository validation and `git diff --check` also pass.

Evidence is retained outside Git under the persistent After Hours state tree;
the final release report records the exact source commit and selected images.
Rollback is the previous local commit or the previous private beta release.
The native Settings override and the prior widget state are not deleted by
these changes.

## Quality classification

The compact everyday composition and Studio review sheet are Functional and
visually improved in isolated review. They remain Experimental/Functional for
owner acceptance because the review is nested and does not replace physical
pointer/keyboard or broader hardware validation.
