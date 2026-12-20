# Dusk appearance

Status: Functional / Experimental pending owner review

## Decision

Add one dark appearance named Dusk to the existing appearance catalog. It uses
an original dusk rail-bridge illustration, a custom Noctalia palette, a native
Noctalia profile, and the same reversible Studio transaction used by the other
appearances. Do not add a separate warm variant: the current illustration and
palette are one coherent dark study, and duplicating its structure would add
maintenance without a distinct tested composition.

The profile keeps Noctalia Settings as the authority for wallpaper, widgets,
bar and dock. The session seed supplies the Dusk wallpaper and its initial
calendar only before Noctalia has written native widget state. Studio applies
the palette and wallpaper through Noctalia's native IPC and stores no parallel
preference state.

## Validation

- Dusk starts with the expected dark mode and `Dusk` custom palette.
- Real isolated Kitty, Dolphin and Firefox clients were reviewed at 1366×768.
- The same clients and surfaces were reviewed on two 1920×1080 outputs at
  `[-1920, 0]` and `[0, 0]`.
- Synthetic MPRIS playback covered Ribbon playing, advancing position,
  paused, long title, read-only fallback, no-player and incomplete-metadata
  states.
- Pointer testing changed `dock.icon_size` from 53 to 57, checked Draft and
  Apply, verified dock/bar reservations, then opened the gallery and tooltip.
- All six appearance profiles started in isolated profiles in the same nested
  Hyprland runtime.
- Repository validation and Noctalia native config validation passed.

Evidence is stored under `$XDG_STATE_HOME/after-hours/previews/dusk-phase5-*`.
It is synthetic nested evidence, not an accepted physical-owner result.

## Limitations

The generated wallpaper provenance is recorded in
`assets/backgrounds/noctalia-creative/dusk.SOURCES.md`; no public asset license
is asserted there. Kitty uses a Dusk-only per-process config in the synthetic
review, so this does not change or make claims about a user's Kitty theme.
Color contrast was checked for the principal Dusk text/accent pairs, but a
physical display review and daily-use acceptance remain outstanding.

The appearance is Functional in the isolated runtime and Experimental for
physical daily use. Nothing in this decision is Accepted.
