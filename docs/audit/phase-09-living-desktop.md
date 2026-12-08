# Phase 09 audit — Living Desktop & Spatial Interaction

## Scope and baseline

This audit covers the work after local commit `b0c342a`. Phase 08 remains
available as the local `phase-08-reference` tag. The artistic reference was
read from the owner-provided document outside the distributable repository;
the repository does not copy that personal reference into public assets.

The implementation was exercised in the live Hyprland session with two
outputs. No Secure Boot, EAC, NVIDIA, kernel, SSH, login-manager, GNOME, KDE,
partition or other operating-system state was modified.

## Implemented changes

- `WindowAtlas.qml` now renders a per-monitor spatial board from live
  workspace toplevel geometry. It shows real positions and sizes, app/title
  identity, active/floating/fullscreen states and workspace drop targets.
- Atlas has keyboard workspace/window navigation, title/app search, activation
  requests and guarded pointer-drag workspace moves. The move path validates
  the live address immediately before dispatch.
- Geometry-only mode is the default. Optional `ScreencopyView` cards use the
  Quickshell Wayland bridge, one in-memory non-live frame at a time per card,
  and never write screenshots to disk.
- `LivingField.qml` is a bottom-layer, non-interactive contextual composition
  that appears only on empty non-fullscreen workspaces and withdraws for
  windows, overlays or fullscreen content. It shares the shell clock and can
  show real MPRIS context.
- Preferences schema 3 adds validated `desktop` and `atlas` sections. Studio
  exposes the contextual field, contextual media and preview opt-in choices.
- No new runtime package or daemon was installed. Waybar and the existing
  installer/rollback paths remain available.

## Visual evidence

All captures below are local runtime evidence in `/tmp/after-hours-previews/phase-09/`
and are intentionally excluded from Git:

- `living-desktop-empty-final.png` — empty DP-1 workspace with the field.
- `living-desktop-reduced-nocturne.png` — empty field with alternate Nocturne
  background and reduced motion enabled; inspected, then reverted.
- `living-desktop-dp3-empty.png` — empty DP-3 workspace at full resolution.
- `both-monitors-empty.png` — 3840×1080 combined empty desktop.
- `atlas-spatial-two.png` — two controlled real Alacritty windows with their
  compositor geometry represented on the board.
- `atlas-preview-opt-in.png` — opt-in, memory-only screencopy frames from the
  same synthetic demonstration windows.
- `studio-living-atlas.png` — Personalization Studio Desk page with the new
  Living Desk and Atlas controls.

The captures were inspected with local image viewing. They contain no private
application content; the Atlas window tests used transient synthetic terminal
services and were stopped after validation.

## Functional validation

- `bash tests/validate.sh`: passed.
- `bash -n scripts/background.sh scripts/install.sh scripts/rollback.sh
  scripts/shell-mode.sh`: passed.
- `jq empty config/personal/preferences.example.json`: passed.
- `scripts/install.sh --dry-run --shell --desktop`: passed and reported the
  expected target, backup plan and simulation mode.
- `hyprctl configerrors`: empty after the Quickshell reload.
- `git diff --check`: passed.
- Quickshell IPC listed the live handlers for overlays, Atlas, Studio and
  workspace focus. Atlas was opened and closed repeatedly.
- Two real controlled terminal windows were observed at compositor positions
  `[20,88]` and `[969,88]` with sizes `[931,972]`. One was moved to workspace 7
  and back to workspace 6 through the guarded Atlas dispatch path; final state
  was restored.
- Contextual field visibility was checked on an empty workspace and after
  opening a window. The field did not reserve space or intercept focus.
- Preview preference was temporarily enabled from a backed-up local preference
  file, the screenshot was captured, and the exact preference file was
  restored. Default is `atlas.previews: false`.
- Reduced-motion and Nocturne Field were applied only for a capture and then
  restored to the pre-test Pigment Room / normal-motion state.

Keyboard handlers and pointer-drag handlers are implemented in the native QML
surface. No input-injection utility was installed, so this audit does not
claim automated physical keyboard or pointer coverage. The direct compositor
move path and the live IPC state were tested; a human should still verify
focus, typing in Atlas search and drag release once before treating the
interaction layer as final.

## Measurements

Measurements used a fresh Quickshell process and 20-second intervals. CPU is
calculated from `/proc/<pid>/stat` user+system tick deltas, not the cumulative
`ps` average. RSS is the process resident set in KiB.

| State | Samples | Mean RSS | Process CPU |
| --- | ---: | ---: | ---: |
| Fresh idle | 20 s | 293045 KiB | 0.150% |
| Atlas open, geometry only | 20 s | 329248 KiB | 0.249% |
| Atlas closed, post-open | 20 s | 315919 KiB | 0.199% |

The six-cycle stability run produced open RSS values of 418220, 418236,
418072, 417008, 417872 and 417752 KiB in the long-lived hot-reload process;
closed values were 406100, 406136, 405700, 404836, 405716 and 405764 KiB.
These values were not used as the clean baseline because the process had
accumulated many QML reloads. They show no monotonic growth across the sample,
but they are not a leak proof.

The preview-on spot sample was 12 one-second samples at approximately
399525 KiB RSS with `ps` reporting 0.000% average CPU; it is retained only as
an indicative capture-mode observation, not as a clean benchmark. No reliable
per-process GPU or VRAM attribution was available, so no GPU claim is made.

## Package and compatibility findings

The installed Quickshell package is `0.3.2-1.1` from the configured CachyOS
extra repository. The fresh log contains only the known warning that the
binary was built against Qt 6.12.0 while runtime Qt is 6.12.1, followed by
normal configuration loading. No downgrade, partial Qt upgrade or rebuild was
performed. The project keeps this limitation visible in the README and
dependencies documentation.

## Limitations

- Atlas previews depend on the installed Wayland screencopy capability and
  are intentionally opt-in. The default geometry path is the portable
  fallback.
- Toplevels can disappear between visual selection and compositor dispatch;
  live address validation and refreshes handle the expected race, but cannot
  guarantee a stable object during arbitrary compositor transitions.
- The field's repeated per-monitor composition is a deliberate first step,
  not a final cross-monitor artwork system.
- No physical input automation was installed. Human verification is still
  required for the exact pointer drag feel, keyboard focus and search typing.
- The measurements are local single-session evidence. They distinguish
  process RSS/CPU from global GPU cost, but they do not prove gaming impact.
- The Qt build/runtime mismatch remains an operational risk and is not solved
  by this phase.

## Reversal and final state

The Phase 09 source changes are reversible through the local commit and the
`phase-08-reference` tag. Waybar remains available with
`scripts/shell-mode.sh waybar`. The temporary preference backup was used during
testing and the live file ended with schema 3, Pigment Room, normal motion,
contextual desktop/media enabled and Atlas previews disabled. Synthetic test
services were stopped, overlays were closed, and no private special-workspace
windows were modified.

The mission report is intentionally kept in the ignored repository-root
`informe.txt`; it is not part of the commit.
