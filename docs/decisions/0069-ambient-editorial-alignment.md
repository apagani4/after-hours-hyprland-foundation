# ADR 0069 — Ambient field alignment and editorial text plane

- Status: Functional / Experimental; visual acceptance pending.
- Date: 2026-12-14.
- Scope: Viaduct ambient first-run seed and `after-hours/ambient-instrument:scene`.

## Context

The open Viaduct ambient field removed the redundant outer card, but the
shorter media composition used a different vertical origin from the taller
calendar. The media scene therefore floated above the calendar's visual axis.
Its title and metadata also sat directly over busy artwork, which reduced
legibility even though the cover itself benefited from remaining open to the
wallpaper.

## Decision

Use the calendar seed's vertical centre for the media scene rather than a
second percentage-based origin. The cover, progress and transport remain open
to the desktop field. When the widget's existing `background` setting is
`false`, give only the editorial text column a quiet, low-opacity reading
plane; the cover is not placed inside a second card. When `background` is
`true`, preserve the established material-backed treatment for compatibility.

This is a first-run Viaduct ambient composition only. Existing native widget
layouts remain authoritative and are not rewritten.

## Alternatives considered

- Keep the previous percentage offset: rejected because the media centre did
  not align with the calendar on the same output.
- Add a full outer card to the open treatment: rejected because it recreated
  the redundant nested-card problem.
- Add a permanent text panel to every mode: rejected; compact and material
  treatments already have their own appropriate surfaces.
- Use a polling or compositor-side layout service: rejected; the seed can be
  expressed through existing configuration and the widget's live MPRIS path.

## Validation and rollback

The isolated ambient fixture verifies the aligned expanded open field, the
editorial text plane, material restoration, compact mode, idle visibility and
real synthetic MPRIS data. Roll back this commit, or set `background = true`
and remove the first-run Viaduct scene seed. The official runtime and saved
native layouts remain unchanged.
