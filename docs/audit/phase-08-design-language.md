# Phase 08 audit — design language and desktop experience

## Scope

This phase continues from local commit `2ca8afc` and preserves that state at
the local tag `phase-07-reference`. It expands the visual and functional
ambition of the shell without replacing the existing preference service,
background helper, MPRIS/PipeWire/NetworkManager bindings, installer,
rollback or Waybar fallback.

The owner-provided artistic direction was read in full. Pigment Room remains a
provisional environmental hypothesis. The new identity work is intentionally
expressed in construction, proportions, typography and interaction rather
than a new wallpaper or palette reset.

## Research findings

The reference [iuer0/dotfiles](https://github.com/iuer0/dotfiles) has a notably broad integrated surface: bar,
side panel, folded desktop widgets, media, appearance, settings, screen-share
picker, screenshot editor, lock/login treatment, sound effects, cursor and
application themes. Its README also describes backup-aware installation and
hardware-specific caveats. This is a useful scope benchmark, not a source for
code or visual identity.

Official Quickshell 0.3.2 documentation exposes `Hyprland.workspaces`,
workspace `toplevels`, toplevel activation and `SystemTray.items`. It also
recommends `Loader`/`LazyLoader` for creating and destroying expensive surfaces
on demand. Atlas is an `Item`, so the existing `Loader` is the appropriate
choice; `LazyLoader` is reserved for non-Item or asynchronous surfaces where it
provides a measurable lifecycle benefit.

## Implemented

- Added product-ambition principles to `AGENTS.md`.
- Added `components/quickshell/ui/` with `AHButton`, `AHIconButton`,
  `AHSlider`, `AHSwitch`, `AHSegmented`, `AHSearchField` and `AHSwatch`.
- Added `ComponentGallery.qml` and standalone `gallery.qml`.
- Added `WindowAtlas.qml`, loaded only while `atlasOpen` is true.
- Added a focused-bar Atlas action and a real conditional SystemTray row.
- Reused the control language in MIX, STUDIO and the launcher search/buttons.
- Added a mapping so the user-facing `nocturne-field` set resolves to the
  existing redistributable `nocturne-*` PNG pair.
- Added ADR 0010 and an expanded roadmap.

## Functional evidence

Full-resolution captures are stored outside Git in:
`/tmp/after-hours-previews/phase-08/`

- `desktop-clean.png`: empty workspace with Pigment Room and the compact bar.
- `component-gallery.png`: standalone interactive control gallery.
- `index.png`: live desktop-entry launcher with real icons and results.
- `mix.png`: live PipeWire/network/display/media/session surface.
- `studio-atmosphere.png`: live Personalization Studio with paired previews.
- `atlas-empty.png`: Atlas over an empty workspace with no private content.
- `atlas-windows.png`: Atlas with two controlled demonstration terminals;
  workspace and focused-window metadata are real.
- `desktop-reduced-nocturne.png`: Nocturne Field with reduced motion enabled.

The exploratory captures that showed pre-existing private windows were
discarded and are not part of the evidence set.

## Performance

After a fresh Quickshell restart, sampled with eight one-second intervals via
`/proc/<pid>/stat` and `VmRSS`:

- idle: mean `261120 KiB` RSS, `0.1250%` process CPU;
- Atlas open: mean `279816 KiB` RSS, `0.1250%` process CPU;
- after repeated Atlas cycles: open RSS approximately `278708–279376 KiB`,
  closed RSS approximately `264848–266044 KiB`.

These are process-local measurements. No GPU or VRAM attribution to
Quickshell was claimed. The open surface adds a bounded QML object tree and
the closed process retains normal Qt/QML cache memory; there was no observed
unbounded growth across four open/close cycles.

## Validation

- `bash tests/validate.sh`: passed.
- `git diff --check`: passed.
- Bash syntax checks for scripts: passed.
- `scripts/install.sh --dry-run --shell --desktop`: passed.
- Live IPC exposes `toggleAtlas` and `studioPage` in addition to the existing
  launcher/control/profile operations.
- Fresh Quickshell log: configuration loaded with no QML error; only the
  known Qt 6.12.0 build versus 6.12.1 runtime warning remains.
- `hyprctl configerrors`: empty.
- Final monitors restored: DP-1 1920x1080 at 74.973 Hz, workspace 6, VRR off;
  DP-3 1920x1080 at 143.981 Hz, focused workspace 2, VRR off.
- No new package, font file, icon pack, daemon or framework was installed.

## Limitations

- Atlas provides metadata and activation, not window thumbnails, drag-and-drop,
  screen sharing or an animation of window geometry.
- Pointer/keyboard automation was not added as a new dependency. Native focus
  and keyboard handlers are present, while interaction evidence used live IPC
  and visual inspection.
- System tray integration is implemented but the host may publish zero tray
  items; no fake item is shown in that case.
- The design language is an expanded hypothesis, not an owner-approved final
  identity.
- The Qt build/runtime warning remains unresolved and no partial upgrade or
  downgrade was attempted.

## Reversal

Use the local tag `phase-07-reference` or `git revert` the Phase 08 commit. In
the live session, `scripts/shell-mode.sh waybar` switches to the fallback and
`scripts/shell-mode.sh quickshell` returns to the native shell. The temporary
preference and background tests were restored before completion.
