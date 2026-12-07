# ADR 0005: editorial ledger composition for Phase 03

## Status

Accepted as the current implementation hypothesis; not a final visual identity.

## Context

The Phase 02 shell was functional but visually conventional: each monitor
received a wide rounded panel, every datum became a peer module, and launcher
and control surfaces were duplicated across outputs. The owner-provided
artistic direction requires composition before effects, useful density, rhythm,
selection and a distinction between the real desktop and a showcase mockup.

## Studies

- **Rail:** a vertical index gives workspaces and actions a strong editorial
  spine. It is memorable, but permanently consumes a larger strip of workspace
  and makes status text less comfortable on a 1080p monitor.
- **Ledger:** an open two-line reading order places identity, focus, workspace
  index, media, status and actions on one quiet horizontal line. It preserves
  the application area and gives the active workspace a clear typographic
  hierarchy without making every item a capsule.
- **Corner:** a compact lower-corner instrument is calm and unobtrusive, but
  the real desktop makes it too easy to overlook and the small workspace index
  loses operational clarity.

## Decision

Use the **ledger** study in `components/quickshell/shell.qml` for this phase.
Keep the other studies executable as comparison paths, but do not merge their
visual elements into the selected shell. The launcher and control center are
shown on the focused monitor only, so a global action does not create duplicate
surfaces on every display.

The composition uses no permanent decorative animation and no blur dependency.
Movement is reserved for state changes that still need to be implemented and
measured. The workspace state is monitor-local through the native Hyprland
monitor model; the Lua-compatible dispatcher remains unchanged.

## Consequences

The selected shell is quieter and more legible in a working desktop, but it
has less immediate visual mass than the Phase 02 panel. The current theme still
uses the After Hours plum family, so future work must test whether identity
survives different wallpapers and application themes rather than relying on
purple alone. Waybar remains the lower-cost recovery path.

## Reversal

The Phase 02 implementation is preserved by the local tag
`phase-02-native-shell-5c0741a`. Revert the working tree to that reference only
with explicit approval; for a live session, stop the shell and start Waybar
through `scripts/shell-mode.sh`.
