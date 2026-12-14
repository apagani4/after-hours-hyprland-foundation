# ADR 0070 — Compact ambient calendar seed

- Status: Functional / Experimental; visual acceptance pending.
- Date: 2026-12-14.
- Scope: first-run desktop widget seed in `scripts/noctalia-session.sh`.

## Context

The Viaduct ambient field now places a real media composition beside the
calendar. At 1366×768 the original 280×320 calendar still occupied more
vertical and visual weight than the neighboring 680×250 media field. Everyday
already used a compact 260×298 seed, and the same density was appropriate for
ambient sessions without changing the user-created widget layout.

## Decision

Use the existing compact 260×298 calendar geometry for first-run `everyday`
and `ambient` seeds. The ambient media field keeps its real 680×250 geometry,
shares the calendar's vertical axis and remains conditional on a wide output.
Only a profile with no native desktop-widget state receives the seed; Settings
and the widget editor remain authoritative afterwards.

## Alternatives considered

- Keep 280×320 in ambient: rejected after full-resolution review because the
  calendar dominated the field and reduced breathing room around the cover.
- Shrink the media composition instead: rejected; the cover and editorial
  hierarchy need their current scale to remain useful.
- Add a fourth permanent behavior mode: rejected; the existing ambient mode
  already expresses the intended behavior and a new mode would fragment the
  profile model.
- Rewrite saved widget positions: rejected; the improvement is restricted to
  first-run defaults.

## Validation and rollback

The ambient fixture now parses the effective Settings TOML and asserts the
260×298 calendar seed before validating idle, playback, material, compact and
hidden states. The 1366×768 capture was reviewed at full resolution. Rollback
is the preceding commit or removal of the ambient branch from the seed; users
with existing native layouts are unaffected.
