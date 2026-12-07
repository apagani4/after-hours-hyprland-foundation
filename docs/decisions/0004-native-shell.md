# ADR 0004: Native shell implementation for Phase 02

**Status:** accepted for the first functional release

## Decision

Implement the primary shell with Quickshell `0.3.2` and QML, retaining Waybar
as an independent fallback. Keep SwayNC as the existing notification daemon,
and use Quickshell's native bindings for Hyprland, PipeWire, NetworkManager,
MPRIS and desktop entries. Do not add a second notification daemon or a
general-purpose polling service.

## Rationale

- Quickshell is installed from an official CachyOS repository and exposes the
  modules required by this release.
- QtQuick makes the layered, editorial composition from the Phase 01 study
  practical while still allowing reactive models and a per-monitor lifecycle.
- `PanelWindow` and `Variants` provide real Wayland layer-shell surfaces for
  every detected screen.
- `PwObjectTracker` makes the PipeWire sink volume both reactive and writable.
- The host uses Hyprland Lua configuration. Workspace activation therefore
  dispatches `hl.dsp.focus({ workspace = N })`, verified against the live
  compositor; legacy textual dispatch is not used.
- Lazy-loading the overlay avoids constructing the launcher and control center
  while they are closed.

## Alternatives and trade-offs

- **Waybar only:** lower measured overhead and a mature fallback, but its
  conventional bar model limits the intended shell composition.
- **AGS/Astal:** no exact official package candidate was available locally;
  adding a GJS/GTK/Astal distribution surface would increase maintenance for
  this QtQuick direction.
- **Eww:** flexible widgets, but it would add another daemon and compositor
  glue without improving the cohesive shell surface.
- **Hybrid notification daemon:** rejected for now because SwayNC already
  exists and replacing it would add unnecessary migration risk.

## Consequences

Quickshell `0.3.2` is pre-1.0 and may introduce breaking changes. The local
package warns that it was built against Qt `6.12.0` while the installed runtime
is `6.12.1`; this must be resolved by normal package maintenance before a
production claim. The shell has higher measured process cost than Waybar, so
Waybar remains the recovery path and gaming impact is not claimed.

## Sources

- https://quickshell.org/about/
- https://quickshell.org/docs/v0.3.2/guide/install-setup/
- https://quickshell.org/docs/v0.3.2/guide/introduction/
- https://quickshell.org/docs/v0.3.2/types/Quickshell.Io/IpcHandler/
- https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire/PwNodeAudio/
- https://quickshell.org/changelog/
