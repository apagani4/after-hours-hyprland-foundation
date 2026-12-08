# ADR 0013 — Everyday instruments and desktop integration

## Status

Implemented as a reversible Phase 11 hypothesis. The owner has not approved
the visual identity as final.

## Context

After Hours already has Quickshell surfaces for media, audio, Atlas, LivingField
and preferences. The next useful layer is not another independent dashboard,
but a small set of everyday actions that can be reached from the shell without
duplicating system daemons or retaining private data unnecessarily.

The host runs Quickshell `0.3.2`, Hyprland `0.57.2`, PipeWire/WirePlumber and
SwayNC. The installed Quickshell binary reports a Qt `6.12.0` build context,
while the runtime is Qt `6.12.1`.

## Decisions

### Native signals for the OSD

The OSD uses Quickshell PipeWire object signals for sink/source volume, mute
and default-device changes, plus SwayNC's aggregate subscription for attention
and DND state. It does not run a high-frequency `wpctl` polling loop. A
short-lived overlay is shown on the focused monitor and withdraws during
fullscreen. Multiple quick changes update one surface instead of spawning a
window per event.

Alternatives considered:

- Polling `wpctl`: simple but unnecessary wakeups and weaker event semantics.
- A separate daemon: more lifecycle and distribution cost for state already
  exposed by Quickshell.
- A permanent overlay: rejected because it adds idle visual and compositor
  activity.

Brightness is not exposed when the host has no compatible backlight device and
`brightnessctl` is unavailable. The project does not display a simulated value.

### SwayNC remains the notification owner

SwayNC remains the only notification server. The shell consumes count and DND
state from `swaync-client --subscribe`, but does not copy notification bodies,
images or actions into QML state. Existing SwayNC history, actions, grouping and
privacy behaviour therefore remain intact.

Quickshell `NotificationServer` was considered because it can provide a native
surface, but adopting it would require transferring ownership of actions,
history, persistence, daemon startup and recovery. That is not justified while
SwayNC is already working and remains the better advanced notification tool.

### Capture and OCR use capability-gated existing tools

`scripts/capture.sh` composes `grim`, `slurp`, Hyprland geometry, `wl-copy` and
Tesseract when present. Region, active-window and monitor capture copy the
result to the Wayland clipboard and save it under the user's Pictures location.
OCR uses a runtime temporary file and copies text only; it does not retain or
upload the source image. Annotation is offered only when Satty or Swappy is
installed. Portal-mediated selection and annotation remain future work.

Hyprshot was not added because it would duplicate the existing primitives.
Satty/Swappy were not installed without an explicit dependency decision.

### Clipboard history is opt-in

`cliphist` is the preferred existing backend when a user explicitly enables
history. It is not installed or started by default. The shell can show a
one-line current clipboard preview in Everyday, but does not run a watcher and
does not retain entries itself. The adapter exposes list/copy/wipe and leaves
retention policy to the selected backend and user configuration.

### Scoped Atlas and LivingField changes

Atlas reduces its secondary workspace rail and keeps previews visually readable
by avoiding an opaque selection fill. LivingField now presents workspace and
occupancy state instead of decorative slogans. Neither change alters window
placement, reserved space or compositor ownership.

## Qt package finding and authorized remediation

Inspection found:

- Installed Quickshell: `0.3.2-1.1` from the configured CachyOS optimized
  repository, built against Qt `6.12.0`.
- Installed Qt runtime: `6.12.1`.
- Arch Extra candidate inspected: `0.3.2-1`, also not a synchronized Qt
  `6.12.1` rebuild.
- `pacman -Qkk quickshell`: 0 altered files in 123 checked files.

No package change was executed. Do not downgrade Qt, perform a partial upgrade,
or replace the package without owner authorization. The reproducible option to
evaluate is rebuilding the official packaging source against the complete
current system:

```bash
mkdir -p "$HOME/src/after-hours-quickshell"
git clone https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell "$HOME/src/after-hours-quickshell"
cd "$HOME/src/after-hours-quickshell"
# Inspect PKGBUILD and source checksums before building.
sed -i 's/^pkgrel=.*/pkgrel=2/' PKGBUILD
makepkg --cleanbuild --syncdeps --clean
sudo pacman -U --needed ./quickshell-0.3.2-2-*.pkg.tar.zst
```

This replaces only Quickshell with a locally built package, may install build
dependencies, and can later be replaced by a repository update. The owner must
inspect the PKGBUILD/checksums and authorize the sudo step. Waiting for a
synchronized repository package is lower risk. The stronger `pacman -Syu`
alternative was not proposed as an executed fix because it is a full system
upgrade and could affect kernel/NVIDIA/EAC-sensitive state.

## Consequences

The new layer is more useful during ordinary work while remaining quiet in the
background. Capture and clipboard capabilities vary by host. The current live
personal Hyprland file contains a `SUPER+SHIFT+S` conflict between screenshot
and workspace movement; the portable baseline does not silently overwrite it,
so owner review is required before installing those binds.

The OSD is visually distinctive but intentionally short-lived. The current
implementation does not claim brightness support, global per-app mixer control,
annotation, portal capture or notification-server replacement.

## References

- [Arch Quickshell package](https://archlinux.org/packages/extra/x86_64/quickshell/)
- [Quickshell changelog](https://quickshell.org/changelog/)
- [Quickshell NotificationServer](https://quickshell.org/docs/v0.3.0/types/Quickshell.Services.Notifications/NotificationServer/)
- [Arch cliphist package](https://archlinux.org/packages/extra/x86_64/cliphist/)
- [wl-clipboard](https://github.com/bugaevc/wl-clipboard)
- [Arch package creation guidance](https://wiki.archlinux.org/title/Creating_packages)
- [Official Quickshell packaging source](https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell)
