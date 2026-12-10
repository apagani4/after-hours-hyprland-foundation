# ADR 0030 — Daily experimental Noctalia layer

## Status

Experimental / Functional. Not promoted to login and not accepted as the
final visual identity.

## Context

The isolated Noctalia foundation now has a real art direction, native Settings
state and one local MPRIS widget, but it was still awkward to start repeatedly.
The media widget was useful in a single expanded layout, and changing the
appearance required either a profile seed switch or manual IPC. The next step
should improve daily use without creating a second preference authority.

## Decision

Keep Noctalia 5.6 as the isolated experimental owner and add three narrow
improvements:

1. `noctalia-session.sh runtime PATH` validates and remembers an explicitly
   approved executable path under private XDG state. It never downloads or
   installs a runtime. `start` remains foreground-only and `restore` remains
   the recovery path.
2. `ambient-instrument` adds a compact layout and retains its expanded layout,
   real MPRIS metadata, local artwork and honest empty state. The update model
   stays tick based on Noctalia's media model; no DSP or second daemon is
   introduced.
3. The same local plugin adds a small appearance panel and bar button. Its
   fixed catalog applies only a palette, shell mode and per-output wallpaper.
   It intentionally preserves native Settings, widgets, favorites and layout.
   Wallpaper uses Noctalia's runtime API; the palette/mode use the explicit
   Noctalia `config-set` IPC command because plugin API 51 exposes read access
   to configuration, not arbitrary config writes.

The panel is an appearance selector, not a theme/disposition editor. Full
layout changes remain in native Settings or the explicit seed-profile command.

## Alternatives

- Continue with only `theme NAME` in the shell script: safe, but not
  discoverable during a session and unable to show the visual choices.
- Build a second STUDIO-like settings application: more control, but it would
  compete with native Settings and create two writers.
- Fork Noctalia: unnecessary for this scope and costly to synchronize.
- Use a local plugin panel plus native APIs: selected. It gives a visible,
  reversible control while keeping the custom surface narrow.

## Technical boundary

Noctalia 5.6 documents native desktop widgets, panel entries, declarative
controls, `noctalia.mediaPlayer()`, `noctalia.outputs()`,
`noctalia.setWallpaper()` and `noctalia.runAsync()` for direct argument arrays.
The implementation stays within API 51. The panel catalog contains fixed
repository-owned choices; it does not accept arbitrary shell text, URLs or
paths from the user.

## Quality classification

- Runtime registration and start/restore path: **Functional / Experimental**;
  real runtime re-test is pending because the previously extracted binary is no
  longer present on this host.
- Theme picker: **Experimental** until loaded by Noctalia 5.6 and exercised
  with pointer input; static manifest and Luau checks pass.
- Ambient Instrument compact mode: **Functional / Experimental**; synthetic
  MPRIS evidence exists from the previous mission, but no installed daily
  player was available in this mission.

## Reversal

Use the historical shell after stopping the foreground Noctalia process, or
run `./scripts/noctalia-session.sh restore`. Remove the local plugin from the
isolated profile or restore a timestamped backup. The runtime registration is
private state and can be replaced only with another explicit `runtime PATH`
operation; no login unit or system package is changed.
