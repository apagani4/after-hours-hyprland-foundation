# ADR 0057 — Remove repeated desktop clocks and align profile bar roles

Status: Functional; isolated visual review pending owner acceptance.

## Context

Full-resolution matrix captures showed the Paper, Atelier and Tidal seeds
displayed a desktop clock while their bars displayed the same current time.
The duplicate information weakened the composition and made the three profiles
feel like independent widget studies rather than deliberate desktop variants.
Their bars also used a single continuous sequence of controls, while Viaduct
and Observatory already grouped navigation, date, media and system actions by
purpose.

## Decision

Use the bar as the primary time anchor in all five profiles. Replace Paper's
desktop clock with a compact calendar, because Paper otherwise loses its only
ambient desktop information. Remove the redundant Atelier desktop clock and
the idle Tidal analog clock; retain Atelier's calendar/media composition and
Tidal's activity-conditioned visualizer.

Calendar widgets retain their natural width (`box_width = 0`). The upstream
calendar uses a fixed internal 340 px grid; a smaller explicit tile clips the
Saturday column instead of scaling the grid. This was observed in the first
release capture and corrected before acceptance of the profile matrix.

Give Paper, Atelier and Tidal explicit navigation, date, media and system
capsule groups. The groups use existing native widgets and contextual panels;
they do not add a runtime patch or a second settings writer. Viaduct and
Observatory keep their already-reviewed group structures.

The change affects only fresh profile seeds. Existing native Noctalia settings
remain authoritative and are not rewritten by the session adapter.

## Alternatives considered

- Keep both clocks and only change their colors: rejected because the repeated
  information remained visible at normal viewing scale.
- Remove every desktop widget: rejected because Paper benefits from a useful
  compact calendar and Atelier/Tidal retain their non-clock ambient studies.
- Add more decorative modules to fill the empty space: rejected because it
  would increase dashboard-like density without improving discoverability.
- Rebuild the bar in the runtime: rejected; the native capsule-group support
  already expresses these meaningful functional roles.

## Validation

TOML parsing, shell syntax and repository validation pass. The release
`3d79ac6d3872-1a3545f82e19` passed the five-profile matrix at 1366×768,
full-resolution inspection of Paper, Atelier and Tidal, the Everyday/Guide
journey, Studio at 931×511, Ambient Instrument and Settings Basic/Advanced.
The Paper and generated Viaduct calendars show all seven weekday columns in
the final captures.

## Rollback

Roll back this commit, or restore the previous `widget_order`, desktop widget
sections and bar member arrays in the three profile seeds. No personal session
state is modified. The previous private release remains available through the
staging rollback path.
