# Phase 11 audit — everyday instruments and desktop integration

## Scope

This audit covers the Phase 11 work from local commit `8697477`: an event-driven
OSD, the Everyday capture/attention/clipboard surface, capture/OCR scripts,
optional cliphist integration, notification aggregation, and focused Atlas and
LivingField refinements.

The artistic direction remains provisional. `direccion-artistica.md` is kept as
an owner-provided reference outside the distributable repository and was read
before implementation.

## Implemented

- Added `AHInstrumentOsd.qml`, a short-lived instrument-like response surface
  for output volume, microphone state and attention/DND changes.
- Added `EverydayDeck.qml` and `ClipboardShelf.qml` with real capture actions,
  OCR, SwayNC attention state, optional cliphist actions and current clipboard
  preview without a shell-owned watcher.
- Added `scripts/capture.sh` for region/window/monitor capture, OCR and
  capability-gated annotation; added `scripts/clipboard.sh` for cliphist.
- Added schema 5 `tools` preferences with validation, migration, reset and
  Personalization Studio controls. Clipboard history defaults to disabled.
- Added a focused-monitor notification indicator to the bar.
- Reduced Atlas workspace-rail weight and changed selection treatment so
  screencopy previews remain visible.
- Replaced LivingField slogans with workspace occupancy/context state.
- Added optional portable capture/OCR bindings to the repository baseline and
  documented the conflict in the current personal file without editing it.
- Added installer/rollback support for optional tools and exported script paths
  through shell mode.

## Architectural findings

SwayNC remains the single notification owner. Quickshell native notification
support is a credible future migration path, but replacing the current daemon
would also replace action, history and persistence ownership. The shell only
consumes aggregate count and DND state.

PipeWire signal bindings are used for OSD state. A polling loop was rejected.
Brightness is omitted because no compatible backlight device or
`brightnessctl` capability was available in the validation environment.

The capture path deliberately uses existing Wayland primitives. Annotation is
not claimed because Satty and Swappy were not installed. `cliphist` is an
official optional backend but was not installed; history remains off by default.

## Package compatibility

The installed package is Quickshell `0.3.2-1.1`, with binary build context Qt
`6.12.0`; runtime Qt is `6.12.1`. The Arch Extra candidate inspected was
`0.3.2-1`, and no synchronized compatible rebuild was available in the
configured repositories. `pacman -Qkk quickshell` reported 0 altered files in
123. No package modification, downgrade or partial upgrade was performed.
The owner-authorized official-package rebuild procedure is in ADR 0013.

## Validation

Commands/results:

- `bash -n scripts/capture.sh scripts/clipboard.sh scripts/install.sh
  scripts/rollback.sh scripts/shell-mode.sh`: passed.
- `luac -p config/hypr/hyprland.lua`: passed.
- `tests/validate.sh`: passed repository hygiene checks.
- `git diff --check`: passed.
- `hyprctl configerrors`: empty after live reload.
- Foreground Quickshell reload: completed with `Configuration Loaded`; no QML
  error, binding loop or crash appeared in the current log.
- Native OSD: real output-volume change produced one visible `OUTPUT RESPONSE`
  indicator with the current percentage, then restored the original volume.
- Everyday: IPC opening succeeded; the clean evidence capture uses synthetic
  clipboard content and contains no notification body or private window.
- SwayNC: subscription state was read and DND was toggled false→true→false;
  the original false state was restored.
- `scripts/clipboard.sh list`: correctly reports the optional backend missing
  when cliphist is not installed; no watcher was started.
- `scripts/install.sh --dry-run --shell --desktop --tools`: planned the
  portable shell, profiles and optional wrappers without writing live files.
- Monitor modes/layout remained DP-1 1920×1080 at 74.973 Hz on the left and
  DP-3 1920×1080 at 143.981 Hz on the right; Hyprland reported no config
  errors. NVIDIA remained on driver 620.85.02. `eac-status` was retried without
  sudo and returned its expected root-required error; no authentication
  bypass was attempted.

Manual owner checklist still required:

1. Resolve the existing personal `SUPER+SHIFT+S` screenshot/workspace-move
   conflict before installing the portable bindings.
2. With a synthetic notification, click an action in SwayNC and open/close
   Everyday with pointer and keyboard.
3. If clipboard history is desired, install/enable cliphist deliberately and
   set a retention policy before using it with sensitive material.
4. Test the capture shortcuts while a fullscreen game is running; no gaming
   performance claim is made by this phase.

## Performance evidence and limits

The long-lived Quickshell process was sampled by `/proc` process RSS and
user/system CPU deltas. The shell remained in the same process while surfaces
were opened and closed; no per-monitor duplicate daemon was started. Short OSD
and capture subprocesses are event-scoped. The final numeric sample table is
also recorded below; it is generated from this session rather than being a
portable project constant.

| State | RSS samples (KiB) | CPU delta samples over 2 s |
|---|---:|---:|
| Everyday closed | 397200, 397196, 397196, 397036, 397040 | 0.0000, 0.9980, 0.0000, 0.0000, 0.4991% |
| Everyday open | 413948, 413744, 413744, 413724, 413724 | 0.4989, 0.4990, 0.0000, 0.4990, 0.4990% |
| Post-close, after 2 s | 393592, 393584, 393556, 393560 | 0.0000, 0.4990, 0.4990, 0.0000% |

The approximate arithmetic means are 397133 KiB / 0.2994% while closed and
413777 KiB / 0.3992% while Everyday is open in this sample. The process RSS
returned to approximately 393.6 MiB after closing, so the open surface did not
remain at its peak allocation in this observation.

These are process-level measurements only. No reliable per-process NVIDIA VRAM
or GPU attribution was available, and they do not prove gaming impact. The Qt
build/runtime warning remains unresolved and limits production-stability
claims.

## Privacy and rollback

Notification bodies are not copied into shell state. OCR source images use a
runtime temporary path and are removed after the text is copied. The optional
clipboard backend is disabled by default. No screenshots, logs, runtime
sockets, clipboard contents or host snapshots are part of the commit.

Before live preference changes, a timestamped backup was created outside the
repository. To return to the previous shell state, use the existing
`scripts/shell-mode.sh waybar` or `scripts/shell-mode.sh stop`; restore the
pre-change preferences backup if necessary. The previous source state remains
available at the parent commit `8697477` until this local commit is deliberately
reverted.

## References

- [Arch Quickshell package](https://archlinux.org/packages/extra/x86_64/quickshell/)
- [Quickshell NotificationServer](https://quickshell.org/docs/v0.3.0/types/Quickshell.Services.Notifications/NotificationServer/)
- [Arch cliphist package](https://archlinux.org/packages/extra/x86_64/cliphist/)
- [wl-clipboard](https://github.com/bugaevc/wl-clipboard)
