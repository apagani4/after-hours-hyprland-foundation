# ADR 0067 — Viaduct ambient field composition

Status: Functional / Experimental; owner visual acceptance pending.

## Context

The Viaduct everyday capture left a large native calendar as an isolated,
opaque card. The existing Ambient Instrument was already validated in
Observatory, but Viaduct's ambient mode did not use the open field beside the
calendar when a real MPRIS player was active.

## Decision

Keep the native calendar as the everyday anchor, but soften its first-run
surface and add the existing Ambient Instrument desktop widget beside it only
when all of the following are true:

- the profile is Viaduct;
- the session mode is ambient;
- the first-run output is at least 1200 logical pixels wide; and
- native desktop-widget state does not already exist.

The media widget remains hidden without a player, uses real MPRIS data, and
keeps its existing compact/expanded setting. Narrow outputs retain the safe
calendar-only seed rather than forcing an overlap. Native Settings and the
widget editor remain authoritative after the first seed.

## Alternatives considered

- Add another always-visible clock: rejected because the bar already anchors
  time and the desktop must not repeat information.
- Add a polling layout daemon: rejected; the seed is static and the widget's
  own MPRIS events already control visibility.
- Replace the calendar with a custom plugin surface: rejected; the native
  calendar is functional and the change is compositional rather than a need
  for new infrastructure.
- Enable the media field on narrow outputs: rejected until a layout that fits
  the native expanded minimum without overlap is available.

## Validation and rollback

The new seed is validated in the isolated ambient review with synthetic MPRIS
content, including idle, expanded and compact states, and in the existing
everyday/behavior reviews. Roll back this commit or remove the conditional
Viaduct scene block from `scripts/noctalia-session.sh`; saved native widget
layouts are not rewritten.
