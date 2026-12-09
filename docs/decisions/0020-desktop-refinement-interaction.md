# ADR 0020 — Desktop refinement: application journey and spatial dock modes

Status: implemented locally; owner acceptance pending

Date: 2026-12-09

## Context

The quality reset corrected the most visible icon and composition failures, but
the shelf still behaved as a static launcher. It did not expose a mature path
for pinning and reordering, and non-favorite applications disappeared from a
monitor when their windows lived elsewhere. INDEX only launched desktop
entries, while Atlas still displayed technical app identifiers in some paths.
The optional Quickshell user service also did not restore the wallpaper before
launch, so an enabled service could reproduce the black-background lifecycle
failure.

## Alternatives considered

### Keep a fixed persistent shelf

Rejected as the only mode. Its measured 88 px shelf plus 24 px bottom inset is
useful for stable work, but it needlessly reserves space for users who prefer a
floating or auto-hidden surface. A fixed boolean also cannot express the
different trade-offs of empty workspaces, single-window work and dense work.

### Add minimization or a private window registry

Rejected. Hyprland does not provide a desktop-style minimization model that
should be invented by the shell. The implementation uses real toplevel
addresses, focus, graceful close, fullscreen, float/tile, workspace and
monitor dispatches. It does not duplicate compositor state in a new daemon.

### Use a new icon pack or app-specific hardcoded map

Rejected. The shared `AHIcon`/FreeDesktop path already resolves the installed
theme. ApplicationDeck and Atlas now improve identity resolution through
Quickshell `DesktopEntries.heuristicLookup()` and `wayland.appId`, while
unknown apps retain an explicit fallback. This avoids changing GNOME/KDE
globally and avoids distributing resources with unclear licensing.

### Show all live window titles in INDEX by default

Rejected for privacy and hierarchy. INDEX shows applications and shell actions
initially; live windows become searchable after the user enters a deliberate
term matching their title or application. This keeps the common launch path
clean and prevents document titles from appearing unexpectedly.

### Enable the optional service or change the login path now

Rejected. The service receives a safe `ExecStartPre` that conditionally runs
the installed background helper, but it remains disabled. No login method,
UWSM, GNOME, KDE or Plasma Login Manager state was changed.

## Decision

1. Add validated schema-11 `desktop.dockMode` values: `persistent`,
   `floating`, `auto-hide`, `smart` and the existing disabled state through
   `dockEnabled`. Keep `dockAutoHide` as a normalized compatibility field for
   older consumers.
2. Reserve only the measured shelf height in `persistent` mode. Floating and
   hidden modes reserve no bottom zone. `smart` remains visible for an empty or
   single-window workspace and withdraws in denser work; fullscreen still
   withdraws the deck per monitor.
3. Keep all real open windows, including windows on other workspaces and
   monitors, in application groups. Use location labels, guarded address
   validation, and context actions rather than simulated minimization.
4. Persist favorite pin/unpin/reorder actions through the existing atomic
   preferences writer. Studio exposes the same behaviour as staged controls.
5. Extend INDEX with real applications, deliberate live-window search and
   shell actions. Keep the existing Loader, preferences and services.
6. Resolve Atlas application labels and icons through the same app-id and
   DesktopEntry model instead of displaying a raw `appId` property that is not
   present on the installed Quickshell model.
7. Make the optional Quickshell systemd unit conditionally run the installed
   wallpaper helper before launching the shell; verify it without enabling it.

The implementation relies on Quickshell 0.3.2 `DesktopEntries`,
`HyprlandToplevel.wayland.appId`, `PanelWindow.exclusiveZone` and Hyprland's
address-targeted dispatch semantics. References:

- https://quickshell.org/docs/v0.3.2/types/Quickshell/DesktopEntries/
- https://quickshell.org/docs/v0.3.1/types/Quickshell/PanelWindow/
- https://wiki.hypr.land/configuring/core/dispatchers/

## Validation

- Fresh repo-backed Quickshell reload with schema 11; no new QML log errors.
- Real synthetic Kitty window on a clean workspace; dock and Atlas captured at
  monitor resolution with no private content.
- Context menu opened by the synthetic toplevel address and visually checked:
  pin, focus, normal close, float/tile, fullscreen, dynamic workspace targets
  and alternate monitor target were present.
- Persistent, floating, auto-hide and smart modes were set in the backed-up
  local preference file and observed through Hyprland client geometry. The
  auto-hide settled capture removed the shelf and grew the client from
  `1880×854` to `1880×966`; persistent mode was restored afterwards.
- INDEX default capture showed applications/actions without live private
  titles. Its live-window search path is implemented but requires owner-led
  keyboard input for acceptance.
- `git diff --check`, shell syntax checks, Lua syntax, JSON validation,
  repository hygiene and systemd unit verification passed.

## Limitations and acceptance

- Pointer and keyboard acceptance is not complete because no safe input
  injection tool (`ydotool`/`wtype`) is installed. IPC, real compositor state,
  QML loading and screenshots were verified. The owner should click an app,
  right-click it, pin/reorder it, search a window title, and switch modes in
  Studio once.
- The Qt build/runtime mismatch remains: Quickshell is built against Qt
  6.12.0 while runtime Qt is 6.12.1. No package or administrative change was
  made.
- The mode geometry check is a live session observation, not a gaming
  benchmark. No claim about VRR, fullscreen performance or GPU/VRAM is made.
- Visual direction remains provisional; this work refines everyday use and
  does not accept a final artistic identity.

## Reversal

- Restore the timestamped preferences backup made before this mission, or use
  Studio Cancel/Reset and select `persistent` in Dock Behaviour.
- Revert the local commit or restore tag
  `phase-desktop-refinement-start-8a1eb83` for repository files.
- Keep `after-hours-quickshell.service` disabled. Use `scripts/shell-mode.sh
  waybar` for the existing fallback.
- The synthetic validation window was closed normally and the workspace was
  restored to its prior working context.
