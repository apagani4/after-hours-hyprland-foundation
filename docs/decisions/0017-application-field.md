# ADR 0017 — Application Field and direct window interaction

Status: accepted as a reversible product iteration

Date: 2026-12-09

## Context

The product-rethink ribbon made running windows visible, but only after work
had started and without a graphical path for launching, closing or organising
applications. The owner still experienced After Hours as a sequence of
panels, and the empty desktop did not explain how to begin.

The installed Quickshell version exposes live Hyprland workspace and toplevel
models, and its `DesktopEntries` service exposes real application entries and
`execute()`. Hyprland 0.57.2's Lua dispatchers can address a window by
`address:` for focus, close, floating/fullscreen changes, workspace moves and
monitor moves. These are sufficient for a first application journey without
inventing minimisation or adding a second resident daemon.

## Alternatives considered

### Keep the top ribbon and add more labels

Rejected. It would improve metadata but preserve the current pattern of a
small strip that appears only after applications are already open.

### Add a separate dock daemon or adopt a complete external shell

Rejected for this iteration. Noctalia and Dux are valid broad-shell
references, but a second task/window service would duplicate state and widen
the lifecycle and distribution boundary. The existing Quickshell shell can
own this first journey with lower migration risk.

### Put artificial title bars on application windows

Rejected. They would interfere with native clients and would make the shell
responsible for a decoration model it does not own.

### Add a per-monitor ApplicationDeck

Selected. The deck is a non-exclusive Quickshell layer with a bottom shelf and
an anchored context menu. It uses real toplevels and desktop entries, keeps
the rest of the input region masked out, and hides only on the monitor whose
active workspace is fullscreen.

## Decision

1. Keep Quickshell as the primary shell and Waybar as recovery.
2. Make `ApplicationDeck.qml` the primary application surface. It is present
   on an empty workspace, shows validated portable favorites, and adds real
   open windows from the current monitor without pretending Hyprland provides
   minimisation.
3. Use normalized desktop-entry identifiers and class/startup-class matching
   to cope with applications whose `.desktop` id differs from their runtime
   class. Favorites are capped at eight strings and never contain commands.
4. Use right-click or press-and-hold for the context menu. Actions operate on
   the verified live window address and include focus, new instance, graceful
   close, float/tile, fullscreen, workspace move and monitor move.
5. Add a small direct-entry row to `LivingField` for search, terminal, files
   and the field guide. It has only local input handlers on those controls;
   the rest of the ambient field remains non-interactive.
6. Add `desktop.dockEnabled`, `dockAutoHide`, `dockShowOpenWindows` and
   `dockFavorites` to schema 8. STUDIO stages, validates and applies the first
   three and edits the favorite list from discovered desktop entries.
7. Restrict the deck's Wayland mask to its shelf and context menu. No full
   screen transparent layer is allowed to consume application pointer input.

## Gaming and multi-monitor consequences

The deck is per-monitor and non-exclusive. A fullscreen workspace hides only
that monitor's deck; the other monitor keeps its own surface. The shell does
not alter VRR, monitor geometry, EAC, NVIDIA or fullscreen policy. The
current implementation still needs owner-led tests with an actual game and
screen hotplug; no gaming improvement is claimed.

## Limitations

- Pointer and press-and-hold actions require a physical owner pass; this
  session could validate the loaded QML, real IPC state and an IPC-opened
  context menu, but no Wayland pointer injection tool is installed.
- There is no minimisation because Hyprland does not provide a reliable
  general minimisation model for this product.
- Favorites are portable desktop-entry ids, but a profile can reference an
  application not installed on another machine; the deck omits unresolved
  entries rather than launching arbitrary commands.
- `ApplicationDeck` is intentionally a first product journey, not a complete
  task manager. Grouped windows, drag-to-monitor and richer per-application
  actions remain future work.
- The known Quickshell Qt 6.12.0 build versus Qt 6.12.1 runtime warning is
  unchanged.

## Reversal

Revert to tag `phase-desktop-experience-start-beb9d4f` or remove the
`ApplicationDeck` variant and schema-8 fields. Stop the shell with
`scripts/shell-mode.sh stop` and recover with
`scripts/shell-mode.sh waybar`. The live preferences migration was backed up
under the local timestamped backup created for this mission.
