# Phase 02 — native shell and distribution preflight

Date: 2026-12-07

## Implementation

The first native Quickshell release is in `components/quickshell/`:

- one `PanelWindow` bar per detected monitor;
- reactive Hyprland workspace buttons and Lua-compatible dispatch;
- clock, MPRIS surface, PipeWire volume, NetworkManager status and session
  indicators;
- lazy control center with a writable PipeWire slider and actions for SwayNC
  and `pavucontrol`;
- lazy launcher backed by the live desktop-entry index and text filtering;
- `IpcHandler` targets for launcher/control toggling and workspace testing;
- centralized visual tokens in `Theme.qml`;
- `scripts/shell-mode.sh` to switch between Quickshell, Waybar and stopped
  states without rebooting or replacing the Hyprland configuration.

The art direction combines Counterpoint's editorial rhythm with Cinematic
depth and Underground restraint. It remains exploratory rather than final.

## Live validation

The shell ran directly on the current Hyprland Wayland session. `hyprctl
layers` showed one top layer-shell bar on each detected monitor and, when the
launcher/control center was opened, one full-screen overlay per monitor.

Verified interactions:

- IPC opened the launcher and displayed live desktop entries.
- IPC opened the control center and displayed the current PipeWire volume,
  active wired network device, display count and focused workspace.
- The PipeWire sink reported 81% and the slider was writable through the
  tracked node.
- Workspace dispatch was tested with the host's Lua form and returned `ok`.
- No live Hyprland configuration was replaced and no login/session service was
  changed.

## Captures

Authentic local captures are in `/tmp/after-hours-previews/` and are excluded
from Git. The set includes the combined desktop, per-monitor desktop views,
the launcher and the control center. The desktop captures include the existing
windows and terminal rather than a static mockup.

## Measurements

Protocol: one process, same Wayland session, three-second warm-up, twelve
samples at 0.5 seconds. RSS and CPU are process values from `ps`. GPU
utilization and VRAM are host-wide NVIDIA values from `nvidia-smi`.

| Client/state | Avg RSS | Avg CPU | Host GPU util | Host VRAM |
| --- | ---: | ---: | ---: | ---: |
| Quickshell bar, overlay closed | 263794 KiB | 6.08% | 4.17% | 709 MiB |
| Quickshell launcher open | 325554 KiB | 3.54% | 3.58% | 795 MiB |
| Waybar equivalent, workspaces enabled | 56356 KiB | 1.07% | 6.83% | 673 MiB |

The Quickshell launcher sample includes the intentionally lazy-created
desktop-entry overlay. The GPU/VRAM figures are not attributable to a single
client; `nvidia-smi pmon` listed Quickshell but reported no per-process memory
value. These measurements do not establish an FPS, frame-time, power or
gaming advantage. Background windows and compositor activity varied between
runs.

## Package and compatibility findings

Quickshell `0.3.2-1.1` is installed from `cachyos-extra-znver4`, signature
validated, and includes Hyprland, PipeWire, MPRIS, networking, notifications,
Wayland and desktop-entry modules. `qs --version` reports `0.3.2`. The package
warns of a Qt build/runtime minor-version mismatch (`6.12.0` vs `6.12.1`), so
the run is functional but not a clean production-stability result.

## GitHub preflight

GitHub CLI is installed and authenticated in the local keyring. No token,
account identifier or credential was recorded. The Git repository has no
remote, and no repository was created, published or pushed. The audit found
and removed host-specific monitor/GPU examples from distributable files,
replacing them with generic local-profile placeholders. Full history is
reachable from the current local branch and `git fsck --full --no-reflogs`
completed without errors.

## Limitations and rollback

This release does not install itself into `~/.config/quickshell`, change
Hyprland autostart, replace SwayNC, implement a lock screen, or provide a
complete media player when no MPRIS player exists. It is intentionally started
from the repository or by the mode script.

Rollback is `scripts/shell-mode.sh stop`; then start Waybar with
`scripts/shell-mode.sh waybar`. Since this phase made no live configuration
file change, no host backup is required. Removing the local shell process does
not alter the active Hyprland, UWSM, NVIDIA, SSH, GNOME or KDE configuration.
