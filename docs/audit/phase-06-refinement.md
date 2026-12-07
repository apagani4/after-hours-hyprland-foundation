# Phase 06 — Refinement & Character audit

Base: `28ec9b7` (Phase 05 result)

## Artistic review

The four Phase 05 representative captures were inspected directly. The
structure was retained because the compact instrument line, focused-monitor
overlays and absence of global dimming were useful. The repeated technical
labels, equal-weight controls and simple vector bands were not retained.

Two environmental studies were rendered offline at 1920x1080 per monitor and
examined before selection:

- `nocturne-litho-left/right`: a printmaking/hatch evolution of Nocturne Field.
  It was discarded as the main direction because its visual grammar remained
  predominantly bands and registration lines.
- `pigment-room-left/right`: irregular displaced brush forms, pigment layers,
  warm light, teal/coral counterpoint and dark reserves. It was selected for
  the live session because it adds material and tension without a permanent
  renderer or decorative widget layer.

The selected pair is original procedural work. No third-party image, font or
traced artwork was added.

## Implemented changes

- Added `Preferences.qml` and `config/personal/preferences.json` as one small
  bounded preference surface for background set, bar height, inset, motion,
  media/network visibility and position.
- Updated development and install paths so the same preference file is used or
  copied beside the named Quickshell shell.
- Refined the bar to 58 px with larger essential text, no persistent monitor
  identifiers/interface names, and drawn search/MIX controls with hover
  tooltips. Workspace state still distinguishes active and occupied spaces.
- Refined the launcher with a single softer surface, real icon lookup and
  fallback marks, keyword-safe ranking, keyboard navigation, scrolling and
  short interruptible open motion.
- Reorganized MIX around a dominant PipeWire output slider, separate mute
  states, network/display context, real notification/audio-device actions and
  a distinct lock action.
- Added `nocturne-litho` and `pigment-room` SVG/PNG studies. The background
  script reads the central JSON choice and can be overridden with
  `AFTER_HOURS_BACKGROUND_SET`.
- Added a one-shot desktop-entry refresh for the observed asynchronous
  Quickshell index population. No permanent polling loop was introduced.

## Captures

All captures are in `/tmp/after-hours-previews/phase-06/` and are excluded
from Git. Studies are under `studies/`; representative images are:

- `review-01-empty-pigment.png`
- `review-02-workbench-pigment.png`
- `review-03-launcher-pigment.png`
- `review-04-mix-pigment.png`

Additional captures cover each monitor, launcher search results, MIX, a local
notification, a real local browser page, terminal/editor windows, tiled and
floating layouts, and a no-effects static frame. Each was checked visually;
the private owner windows visible in the live session were not used as
evidence.

## Functional validation

- `qs list --all` showed one live shell instance after the QML reload.
- Quickshell logs ended with `Configuration Loaded`; the known Qt ABI warning
  remains. The launcher displayed 14 live desktop entries after the startup
  refresh and accepted real filtering/reopening through its IPC target.
- `hyprpaper listactive` showed `pigment-room-left.png` on the left monitor
  and `pigment-room-right.png` on the right monitor.
- `hyprctl layers` showed one 58 px Quickshell top layer on each 1920x1080
  monitor. The existing Lua syntax and reserved zone were preserved.
- `bash -n scripts/background.sh scripts/install.sh scripts/rollback.sh
  scripts/shell-mode.sh` passed; `jq empty config/personal/preferences.json`
  passed.
- Search ranking was checked with real desktop entries. Empty, populated,
  launcher and MIX states were opened and closed through the live shell. No
  microphone mute or session lock was triggered destructively.

## Performance and stability

The fresh Phase 06 sample used a newly restarted Quickshell process and 15
one-second observations. CPU was calculated from the process user/system time
difference in `/proc/<pid>/stat`, using the system clock tick rate; RSS came
from `VmRSS` in `/proc/<pid>/status`.

- Quickshell idle: mean `298066 KiB` RSS, range `298044–298104 KiB`, mean
  process CPU `0.132%`.
- First six alternating launcher/MIX open-close cycles: RSS rose from
  `298044` to `306804 KiB` (`+8760 KiB`), then settled at `306120 KiB` across
  five one-second readings.
- Second six cycles: `306096` to `306300 KiB` (`+204 KiB`). No unbounded
  growth was observed; the first-use allocation/cache retention is real.
- Final host-wide NVIDIA observation: `1% GPU`, `808 MiB VRAM`. This is a
  global figure, not Quickshell attribution. `nvidia-smi` exposed no
  Quickshell compute-process VRAM entry.

Phase 05 remains the historical comparable baseline: Quickshell idle
`306804 KiB / 0.300%` versus Waybar `56242 KiB / 0.373%`. The measurement
method and session state were not identical enough to claim a performance
improvement; the new data is evidence of current behavior, not a benchmark
win. The selected PNGs and QtQuick scene still make Quickshell the higher
memory primary, while Waybar remains the recovery path.

The Qt 6.12.0/6.12.1 mismatch is still visible in the fresh log and was not
hidden, downgraded or worked around with a local binary. No permanent polling
loop or continuous animation was added.

## Portability and limitations

The SVGs scale beyond 1080p and the runtime background helper orders monitors
by their live x-coordinate. The preference schema does not yet expose a GUI,
per-monitor arbitrary image paths, reduced-motion system preference or a
complete recent-app history. Those are intentionally deferred. The helper
accepts only known bundled sets or the user's explicit future extension; it
does not download external resources.

The live test shell was launched directly with `qs -p` and an explicit
preference path. The normal UWSM/Plasma Login Manager route was not changed.
NVIDIA, EAC, Secure Boot, kernels, SSH, GNOME, KDE and other systems were not
modified. `eac-status` was not rerun without sudo; no authentication bypass
was attempted.

## Reversal

The Phase 05 implementation remains available at commit `28ec9b7`. Restore
those files from Git, then run `scripts/background.sh stop` and start it with
`AFTER_HOURS_BACKGROUND_SET=nocturne-field`. To leave the shell, run
`scripts/shell-mode.sh waybar`; to restore the current shell, run
`scripts/shell-mode.sh quickshell`. The existing verified host backup and
rollback procedure remain unchanged.

## Commit

The local commit for this mission is recorded in Git after the final checks.
No remote was contacted and no push was performed.
