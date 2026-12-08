# ADR 0012 — Phase 10 sound and atmosphere

## Status

Implemented as a reversible Phase 10 hypothesis. Listening Room, the native
PipeWire peak field, the expanded MIX surface and the Atmosphere study are
functional, but the musical direction is not an owner-approved final identity.

## Context

After Hours already had reactive MPRIS and PipeWire bindings, but music was
represented as a small status line and MIX had not yet established a distinct
relationship between sound, the desktop field and the visual language. This
phase needed more depth without adding a permanent audio daemon, capturing a
microphone by default, storing audio, or turning the shell into a dashboard.

The installed environment provides Quickshell `0.3.2`, Hyprland `0.57.2`,
PipeWire and WirePlumber. The installed Quickshell binary reports a build
against Qt `6.12.0` while the runtime is Qt `6.12.1`; no partial upgrade,
downgrade or system package replacement was authorised or performed.

## Alternatives considered

### Media transport

- **Quickshell MPRIS**: selected. It exposes real player identity, metadata,
  cover URL, transport capabilities, position and seeking through the existing
  reactive service. The UI checks capability flags before showing actions.
- **Playerctl or a custom D-Bus service**: rejected for the shell path. It
  would duplicate an existing binding and require process or polling glue.
- **A second media daemon**: rejected. It adds lifecycle and distribution cost
  without providing information unavailable through MPRIS.

### Audio response

- **Quickshell `PwNodePeakMonitor`**: selected as an opt-in, surface-scoped
  output monitor. It is enabled only while MIX or Listening Room is open and
  preferences permit visualisation and analysis. The visual Canvas samples the
  latest real peak at 30 Hz rather than repainting at audio-event frequency.
- **CAVA**: investigated but not installed. CAVA is available from Arch Extra
  and could provide spectral data, but it would add an external process and
  configuration surface. The first useful After Hours response only needs a
  peak envelope, so the native API has a better lifecycle and portability
  profile. A future spectrum study must compare it with measurements first.
- **Custom DSP**: rejected. It would duplicate mature audio-analysis code and
  create unnecessary privacy, CPU and maintenance obligations.
- **Microphone capture**: rejected. The monitor targets the default output
  node; it does not open or record the microphone.

### Application routing

The shell keeps output volume, input volume and mute controls through tracked
native nodes. Per-application routing is delegated to pavucontrol. An initial
attempt to enumerate untracked stream nodes while the peak monitor created its
own PipeWire object produced a binding loop in Quickshell `0.3.2` and a
segmentation fault in the PipeWire bridge. The unstable enumeration was
removed rather than presented as a false live mixer. This is a deliberate
limitation until a stable tracked-node API is available.

## Decision

Implement three related but distinct surfaces:

- **Listening Room** is an opaque, full-plane MPRIS controller. It uses real
  title, artist, album, player identity, position and capability flags. A
  missing cover URL gets an original record-like fallback rather than a fake
  cover. The player list is real and selection is local to the active shell.
- **MIX** is a compact audio console. It presents output and input controls,
  an optional real peak response, a direct Listening Room transition and an
  honest pavucontrol hand-off for stream-level routing. Notifications and lock
  remain secondary actions.
- **Atmosphere** is extended with paired monitor previews, material notes and
  palette swatches. Background choices do not change automatically with a
  song; dynamic palette response is limited to the optional visual field and
  remains disabled by default.

`LivingField` uses real MPRIS context only on an empty workspace and now
distinguishes playing and paused states. It withdraws when Listening Room is
open, when a window appears, or when fullscreen is active.

Schema 4 adds the validated `media` section:

```json
{
  "listeningRoom": true,
  "visualizer": true,
  "audioAnalysis": true,
  "colorResponse": false,
  "visualizerStyle": "ribbons"
}
```

`visualizerStyle` is functional: `ribbons`, `orbit` and `quiet` produce
different drawing constructions. Preferences are still written through the
existing normalisation and atomic persistence path; no command execution is
encoded in the profile.

## Evidence and API references

The decision is based on the installed API and live tests, not on simulated
values. Relevant official references are:

- [Quickshell MprisPlayer](https://quickshell.org/docs/v0.3.0/types/Quickshell.Services.Mpris/MprisPlayer/)
- [Quickshell PwNodePeakMonitor](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire/PwNodePeakMonitor/)
- [Quickshell PwNode](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire/PwNode/)
- [Quickshell PwNodeAudio](https://quickshell.org/docs/v0.3.0/types/Quickshell.Services.Pipewire/PwNodeAudio/)
- [Quickshell Pipewire singleton](https://quickshell.org/docs/v0.3.1/types/Quickshell.Services.Pipewire/Pipewire/)
- [Arch Extra CAVA package](https://archlinux.org/packages/extra/x86_64/cava/)
- [CAVA PipeWire configuration](https://github.com/karlstav/cava/blob/master/example_files/config)

## Consequences

The common idle path remains free of an analyzer process and no audio monitor
node remains after the surfaces close. Opening a visual surface has a measured
CPU cost from the native peak monitor; users who prefer lower activity can
disable `audioAnalysis` or `visualizer` in Personalization Studio. The feature
is therefore intentionally opt-in at the activity level even though the
schema default enables the visual study for this development release.

The current Qt/Quickshell mismatch remains a release limitation. The crash
caused by the first untracked stream enumeration was reproduced once, traced
to the binding loop immediately before the PipeWire crash, and removed. No
recurring crash occurred after restarting through the supported shell-mode
environment and exercising MIX and Listening Room repeatedly.

## Verification and rollback

- Run `scripts/shell-mode.sh waybar` to stop the native shell and retain the
  fallback bar.
- Run `scripts/shell-mode.sh quickshell` from the repository root to restore
  the native shell with the required preference and asset environment.
- Restore the Phase 09 implementation with the local commit immediately before
  this phase, or revert this phase commit after review.
- Stop the temporary controlled audio player used for validation before using
  the machine normally; no test media is part of the repository.

The full command-level results and limitations are recorded in the Phase 10
audit.
