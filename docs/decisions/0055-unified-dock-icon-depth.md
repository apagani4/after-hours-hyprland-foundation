# ADR 0055 — Unified dock icon depth

Status: Functional; isolated visual review pending owner acceptance.

## Context

The five appearances intentionally use different dock materials, positions and
densities. Their icon treatment had nevertheless diverged: Viaduct and
Observatory disabled per-icon shadows, while Paper, Atelier and Tidal retained
them. Full-resolution captures showed darker halos around the latter icons,
which competed with the surface material and made the same application family
feel inconsistent between appearances.

## Decision

Disable `dock.icon_shadow` in Paper, Atelier and Tidal. Keep each dock's own
surface shadow, opacity, blur, radius, scale and indicators unchanged. Depth is
therefore supplied by the dock material and active-state treatment rather than
by a separate shadow behind every application glyph.

This is a profile-level visual decision, not a new theme, runtime patch or
second settings authority. Native icon resolution and the user's native icon
theme remain authoritative.

## Alternatives

- Keep per-icon shadows everywhere: rejected because the halos were visible in
  full-resolution captures and varied with the application artwork.
- Remove all dock surface shadows: rejected because it would alter intentional
  material separation and exceed the scope of this correction.
- Replace the icon theme: rejected; application icon provenance and native
  fallback are separate from shell icon depth.

## Validation

The five-profile isolated matrix is rerun at 1366×768, followed by full-size
inspection of Paper, Atelier and Tidal with the same synthetic application
set. Everyday and Studio regression fixtures remain required before staging a
private release.

## Rollback

Restore the three `icon_shadow` values to `true`, or roll back the local commit
and private release. No personal session configuration is modified.
