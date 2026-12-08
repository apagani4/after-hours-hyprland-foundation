# Phase 10 audit — sound and atmosphere

## Scope

This audit covers the Phase 10 changes from local commit `e4e36ca`: native
MPRIS Listening Room, PipeWire peak response, the evolved MIX surface,
Atmosphere previews and material tokens, LivingField media state, and schema 4
preferences.

The work was exercised in the existing Hyprland session without changing
Secure Boot, EAC, NVIDIA, kernels, SSH, partitions, login manager, GNOME, KDE
or other operating systems.

## Implementation

- Added `ListeningRoom.qml` with real player selection, metadata, artwork URL
  handling, position, capability-gated transport controls and a generated
  record fallback when a player has no cover URL.
- Added `MixSurface.qml` with output and input PipeWire controls, mute actions,
  real output peak response, pavucontrol hand-off and secondary notification /
  lock actions.
- Added `AHSonicField.qml`; it uses native output peak data, renders organic
  `ribbons`, `orbit` or `quiet` constructions, optionally shifts its own
  response colours, and throttles drawing to 30 Hz only while visible.
- Added the Listening Room action to the Field bar and made surface state
  mutually exclusive with INDEX, STUDIO and Atlas.
- Added schema 4 media preferences with validation and migration defaults.
- Added material notes, palette swatches and labelled primary/counter monitor
  previews to STUDIO / Atmosphere.
- Added playing/paused MPRIS state and album context to LivingField.
- Made INDEX and MIX privacy veils opaque. STUDIO was also made opaque so
  private application pixels are not legible behind a preference surface.
- Removed unstable untracked per-application PipeWire enumeration after it
  caused a binding loop. Stream routing remains available through pavucontrol.

## Architecture research

The installed package was verified as Quickshell `0.3.2-1.1` from the
configured CachyOS/Arch-compatible repositories. `cava` is listed by Arch
Extra but was not installed. Native MPRIS and PipeWire APIs were available in
the installed build. The official references and trade-offs are recorded in
[`docs/decisions/0012-phase-10-sound-atmosphere.md`](../decisions/0012-phase-10-sound-atmosphere.md).

Native MPRIS was tested with an isolated Haruna player and a generated local
test WAV containing only controlled tones. The real MPRIS metadata exposed a
title, duration, player identity and position, but no artist, album or artwork
URL. The UI therefore showed the real title and honest fallback labels; it did
not invent cover art or capabilities.

## Functional tests

- Quickshell started through `scripts/shell-mode.sh quickshell` with explicit
  session and asset environment; configuration loaded successfully.
- MIX opened and closed repeatedly after the PipeWire enumeration fix with no
  new crash and no binding-loop message in the current log.
- Listening Room displayed the real Haruna title, player, elapsed position
  and duration. `playerctl` pause and play changed the surface from PLAYING to
  PAUSED and back. A seek command changed the position to approximately five
  seconds. Previous/next remained capability-gated because the test player
  exposed neither capability.
- Output peak data appeared in MIX as a real percentage while the test audio
  played. PipeWire showed a Haruna output stream and a Quickshell peak monitor
  only while the analysis surface was open.
- After closing all surfaces, the Quickshell audio monitor node disappeared;
  only the Haruna test stream remained.
- LivingField showed real `CURRENT SIGNAL / PLAYING`, title, player and album
  fallback on an actually empty workspace.
- STUDIO / Atmosphere rendered both complementary monitor previews, material
  description and palette swatches using the supported shell-mode asset path.
- Screens were captured at full monitor resolution in
  `/tmp/after-hours-previews/phase-10/`, including Listening Room, paused
  state, MIX, clean Atmosphere and LivingField.
- `jq empty` passed for the live preference file and the example schema.
- QML was loaded by the real Quickshell process; no QML error, binding-loop or
  fatal message was present after the final restart and interactions.

## Performance measurements

Measurements used process CPU ticks from `/proc/<pid>/stat`, RSS from
`/proc/<pid>/status`, four consecutive four-second intervals and the same
Quickshell process. These are process measurements, not total system power,
GPU or VRAM measurements.

Observed Phase 10 samples from a fresh Quickshell restart:

| State | RSS samples (KiB) | CPU samples per 4 s interval |
| --- | --- | --- |
| Closed, test playback active | 289612, 289632, 289632, 289632, 289576 | 0.250, 0.500, 0.000, 0.500% |
| Listening Room, playback and native peak analysis | 342028, 342980, 339692, 341072, 340596 | 7.000, 7.000, 7.250, 6.750% |
| MIX, playback and native peak analysis | 345684, 347616, 346420, 346320, 346272 | 2.750, 2.750, 2.750, 2.500% |
| Listening Room, same playback with `audioAnalysis=false` temporarily (warm diagnostic) | 415564, 420904, 420452, 419880, 423376 | 0.250, 0.500, 0.500, 0.250% |

The RSS comparison includes QML surface allocation and image/cache retention;
the warm analysis-disabled sample is not directly comparable to the fresh
restart samples. The CPU separation is clear. The analysis-disabled preference
was restored from a temporary backup immediately after the test and validated
as `true`. A fresh long-term benchmark should be repeated after the Qt package
is rebuilt, because the current runtime/build mismatch can affect both memory
and stability.

The 30 Hz Canvas throttle did not materially reduce the measured 6.5–7.75%
range, so the dominant cost is likely the native peak monitor / PipeWire bridge
rather than the Canvas itself. This is documented instead of being presented
as an optimisation claim. Five alternating Listening Room/MIX open-close
cycles ended at 354880 KiB from a 333468 KiB pre-cycle sample; intermediate
samples ranged from 353676 to 356096 KiB, so the test did not show monotonic
growth, but surface caches remain resident. No CAVA process was present.

## Failure and limitation record

The first MIX implementation dynamically enumerated untracked PipeWire stream
objects while `PwNodePeakMonitor` created its internal monitor node. Quickshell
reported a binding loop on `audioStreams` and crashed in the PipeWire native
bridge. The crash dialog reported the known Qt mismatch. The dynamic list and
per-stream controls were removed; a pavucontrol route is shown instead. After a
fresh start with the supported environment, MIX and Listening Room were opened
repeatedly without reproducing the crash.

Remaining limitations:

- The package still needs a compatible official Quickshell rebuild against the
  installed Qt runtime; no safe package change was available or authorised in
  this mission.
- CAVA/spectral analysis is not implemented. The current native field is a
  peak-responsive study, not a frequency spectrum.
- Album artwork is only rendered when the MPRIS player supplies a usable
  `trackArtUrl`; the controlled WAV player did not supply one.
- Per-application volume and device routing remain in pavucontrol because the
  untracked-node path was unsafe on this build.
- GPU and VRAM attribution to Quickshell was not measured; no claim is made.
- The live test used one controlled player. Private user media was not
  interrupted or inspected.

## Reversal and cleanup

Before final hand-off, stop the temporary user audio service, close all shell
surfaces, restore the normal focused workspace arrangement and verify no test
media process remains. Use `scripts/shell-mode.sh waybar` for immediate shell
fallback or the commit before Phase 10 for source rollback. Do not copy the
temporary screenshots or audio files into the repository.
