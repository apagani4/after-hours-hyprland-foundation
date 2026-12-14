# ADR 0062 — Mode-aware calendar composition

Status: Functional / Experimental; owner visual acceptance pending.

## Context

The five profiles already distinguished `everyday`, `ambient` and `gaming`
for dock reservations and media visibility, but their first-run calendar seed
used the same 280×320 composition in everyday and ambient. On a working
desktop that left the calendar visually heavier than necessary, while ambient
users had no larger canvas option through the session mode.

## Decision

Keep the existing native calendar widget and first-run overlay, but make its
seed follow the selected session mode:

- `everyday`: 260×298, leaving more room for applications and the dock;
- `ambient`: 280×320, preserving the more generous environmental composition;
- `gaming`: desktop widgets remain hidden, so the seed dimensions have no
  resident visual or update cost.

The short-output rule remains 260×298 and still derives placement from the
logical output and dock reserve. The overlay only writes these defaults when
the isolated profile has not yet acquired native Settings state. Edited
widget positions and sizes remain authoritative; no watcher or polling
process is introduced.

## Alternatives considered

- Keep one size for all modes: rejected; it makes everyday unnecessarily
  dominant and wastes the existing behavior-mode distinction.
- Add another appearance: rejected; this is a behavior/composition choice,
  not a new visual identity.
- Reposition widgets continuously: rejected; it would compete with the
  native editor and add activity when the desktop is idle.

## Validation and rollback

The staged release is checked with the five-profile everyday matrix and an
ambient capture. Rollback is the prior release or removal of the mode-aware
dimension variables in `scripts/noctalia-session.sh`; native Settings values
are not migrated.
