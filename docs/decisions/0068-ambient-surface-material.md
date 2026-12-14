# ADR 0068 — Ambient Instrument surface material

- Status: Functional / Experimental; visual acceptance pending.
- Date: 2026-12-14.
- Scope: `after-hours/ambient-instrument:scene`.

## Context

The Viaduct ambient seed already requested `background = false` for its
media scene, but the declarative widget ignored that setting and always drew
an exterior material. The result made the music composition read as a card
inside another desktop composition, despite the available field beside the
calendar.

## Decision

Declare `background` as a real boolean widget setting with a compatibility
default of `true`, and make all idle, compact and expanded scene surfaces
honour it. Viaduct's wide ambient seed uses `false`, allowing the real cover,
metadata, progress and transport controls to sit directly in the desktop
field. Existing widgets and profiles retain the historical material unless a
user or profile explicitly selects the open treatment.

The Spanish catalog now includes the plugin's settings labels and descriptions
so this new choice does not reintroduce a mixed-language Settings surface.

## Alternatives considered

- Remove every material from the widget: rejected because Paper, Atelier and
  user-created widgets need a legible default.
- Add a second widget or runtime patch: rejected; the existing declarative
  setting is sufficient.
- Change only the Viaduct profile without exposing the setting: rejected;
  the visual decision must remain editable and reversible through native
  widget settings.

## Validation and rollback

The isolated ambient fixture now verifies expanded open-field rendering,
material restoration, removal of the material, compact rendering, idle
visibility and real MPRIS data. Rollback is the ordinary native widget
setting: set `background = true` or remove the explicit value, then restart
the experimental profile if required. The official runtime is unchanged.
