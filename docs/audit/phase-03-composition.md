# Phase 03 — composition and identity audit

Date: 2026-12-07

## Artistic input and scope

The owner-provided `direccion-artistica.md` reference was read in full. Its
principles were treated as judgment criteria, not as a closed visual brief.
The current ledger selection is an agent hypothesis informed by the real
captures; it is not a confirmed final identity. The repository does not copy
the source document or any unpublished artwork.

## Critical review of Phase 02

The Phase 02 shell was technically successful, but its composition had four
visual liabilities:

1. The repeated rounded panel gave every datum the same weight.
2. The brand, monitor name, ten workspaces, MPRIS placeholder, network, audio,
   clock and two action buttons competed in one horizontal row.
3. The same launcher and control center appeared on both monitors, producing
   duplicated visual mass instead of a focused interaction.
4. The empty MPRIS label and monitor identifiers occupied space even when they
   carried no useful information.

The new version removes the enclosing bar surface, uses an open baseline,
reserves accents for focus and interaction, shows workspace state per monitor,
and only creates the overlay on the focused output.

## Composition studies

The studies were executed as native Quickshell configurations against the same
live Hyprland session, wallpaper and windows. Authentic captures are stored
outside Git in `/tmp/after-hours-previews/phase-03/`:

- `study-rail-desktop.png`: vertical workspace spine and instrument rail.
- `study-ledger-desktop.png`: open editorial line.
- `study-corner-desktop.png`: quiet lower-corner instrument.
- `selected-desktop-both-v2.png`: selected shell with both monitors.
- `selected-launcher-final-both.png`: live desktop-entry search overlay.
- `selected-control-final-both.png`: live PipeWire/network/session controls.

Visual inspection was performed directly on these PNGs. The selected ledger
survives the no-blur/no-animation comparison because its hierarchy depends on
alignment, scale, hairline and spacing rather than glow. The rail has the
strongest signature but sacrifices more application width. The corner is the
least intrusive but too easy to miss in daily use.

## Functional validation

- Quickshell `0.3.2` loaded the selected shell with no QML configuration errors.
- `hyprctl layers` showed one top layer bar per monitor and one overlay only on
  the focused monitor when opened.
- IPC opened and closed the launcher and control center.
- Live desktop entries appeared in the launcher.
- The control center showed the current PipeWire volume, network, display count
  and Hyprland workspace.
- Workspace IPC moved focus to workspace 2 on its monitor and restored
  workspace 6 on the original monitor.
- The second monitor displayed its own active workspace instead of the global
  focused workspace.
- Waybar was started from the existing reference configuration and stopped
  cleanly after measurement.

## Resource comparison

Protocol: same Wayland session and windows; five-second warm-up; fifteen
one-second samples; `ps` for process RSS/CPU; `nvidia-smi` for host-wide GPU and
VRAM. No animation was running in the selected shell. Host GPU and VRAM cannot
be attributed to an individual client, and `ps %CPU` is a sampled process
counter rather than a frame-time measure.

| Client/state | Avg RSS | Avg process CPU | Avg host GPU | Avg host VRAM |
| --- | ---: | ---: | ---: | ---: |
| Quickshell ledger, idle | 264892 KiB | 0.87% | 6.27% | 744 MiB |
| Quickshell ledger, launcher open | 279343 KiB | 0.67% | 6.47% | 791 MiB |
| Waybar equivalent | 56289 KiB | 0.53% | 6.60% | 698.5 MiB |

The current Quickshell design therefore remains materially heavier in process
RSS than Waybar, while these samples do not establish a meaningful GPU or
gaming difference. The launcher increases Quickshell RSS by about 14 MiB in
this run, which is consistent with its lazy-loaded desktop-entry surface but
not a general performance claim.

## Technical changes

- Added `Phase03Shell.qml`, `StudyBar.qml` and `StudyOverlay.qml`.
- Added executable `study-rail.qml`, `study-ledger.qml` and
  `study-corner.qml` entry points for comparison.
- Reworked `Theme.qml` into semantic shared tokens and reduced surface use.
- Selected the ledger study in `shell.qml`.
- Centralized the clock pulse in one shell timer instead of one timer per
  monitor.
- Preserved Waybar and the Phase 02 shell activation/reversion workflow.

## Limitations

- Quickshell still reports the package/runtime Qt minor-version mismatch
  (`6.12.0` versus `6.12.1`). It loaded and operated, but this remains a
  package-maintenance limitation.
- The live MPRIS state was empty during capture, so the media area shows the
  intentional quiet state rather than a playing track.
- No separate microphone, lock, portal-sharing, fullscreen VRR or gaming
  workload test was performed in this phase.
- The design has not yet been reviewed across unrelated wallpapers, scale
  factors or non-NVIDIA GPUs.
- No permanent Hyprland autostart or active configuration replacement was
  made.

## Rollback

Stop the selected shell and start the fallback with
`scripts/shell-mode.sh waybar`. The Phase 02 source remains available at the
local tag `phase-02-native-shell-5c0741a`; no host configuration file was
modified by this phase.
