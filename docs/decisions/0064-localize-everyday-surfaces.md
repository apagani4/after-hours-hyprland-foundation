# ADR 0064 — Localize everyday After Hours surfaces through the plugin catalog

- Status: Functional / Experimental; owner visual acceptance pending.
- Date: 2026-12-14.

## Context

STUDIO, Guide and Displays already used the native plugin translation catalog,
but the spatial overview and the media ribbon still exposed English labels,
states and tooltips in an otherwise Spanish session. Ambient Instrument also
rendered raw MPRIS states such as `Playing` and `Paused`.

## Decision

Use the existing `noctalia.tr` catalog for the spatial overview, the media
ribbon, Ambient Instrument's idle and playback states, transport tooltips and
the Studio bar tooltip. Keep compositor commands, window identity, layout and
MPRIS data unchanged.

The translation layer is presentation-only. It does not create another
settings authority, add polling, change capture policy or alter the five
appearances.

## Alternatives considered

- Leave the English strings in place: rejected because the mixed language was
  visible in daily navigation and contradicted the already localized surfaces.
- Add a separate localization service: rejected as unnecessary duplication.
- Translate raw compositor or player identifiers in their providers: rejected;
  identifiers remain stable and only user-facing labels are translated.

## Validation and rollback

JSON catalogs are parsed by `tests/validate.sh`; nested Guide, overview and
media fixtures must be rerun against the staged release. Rollback is the
previous private release; removing this commit restores the previous English
fallbacks without changing native configuration.
