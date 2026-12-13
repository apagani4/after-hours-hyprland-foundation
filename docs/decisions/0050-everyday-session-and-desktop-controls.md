# ADR 0050 — Session lifetime and everyday desktop controls

Functional in isolated Hyprland 0.57.2 with Noctalia v5.6.0 and patches 0001–0013.
Physical and artistic acceptance pending.

## Session

The old staged start replaced its foreground process with the Bash supervisor.
Fish kept waiting. Closing the controlling terminal reproduced the hangup and
the end of the beta in a disposable PTY. The widget editor is independently
exercised with native input, client focus and two outputs.

The default start makes a Linux session without a controlling terminal,
redirects standard streams and keeps desktop ownership with the existing
launcher. A pipe acknowledges readiness after the binary answers on its
verified socket. The detached waiter keeps the staged release lock until the
launcher exits. After abnormal exit it retries recovery only for its own
session lease. The native runtime keeps a separate PID and inode identity and
does not inherit the release lock. The launcher can retire stale sockets
fingerprinted at readiness, after confirming the old listener is gone.
Foreground diagnostics still use Ctrl-C.

A transient systemd user unit could use the journal but would require a
manager lifecycle, an environment handoff and an isolated user manager test.
A shell background job leaves terminal, logging and crash behavior dependent
on the caller. The detached launcher uses existing locks and the same nested
test boundary. Every start requires an explicit command.

## Launcher and Settings

Use the Hyprland 0.57 standalone modifier release binds for left and right
Super. Install them for the experimental session, skip them when a standalone
binding already exists or in gaming mode, and remove only the Lua handles
created here. A compositor reload clears these temporary bindings. Fullscreen
on the focused workspace blocks invocation. Native panels and the launcher
keep their search, focus, Escape and dispatch. Patch 0011 holds an already
configured auto-hide dock open on the launcher's output. It reuses auto-hide
animations and regions and writes no setting. Manual opening of the native
launcher shares the behavior.

Patch 0012 moves technical bar arrangement and typography controls behind
Noctalia's existing advanced filter. Patch 0013 defaults to Basic when no
explicit preference exists, lets filter groups wrap and puts long segmented
controls below their descriptions. Search, native reset and advanced overrides
stay in Settings. Spanish changes are limited to the routes and labels reviewed.

## Windows and outputs

Overview offers explicit maximize and restore. It checks the client and its
current state in the same compositor evaluation as the dispatch. The
maximized mode respects reserved space and the shortcut does not toggle a
genuinely fullscreen window. The overview keeps the initial viewport geometry
as focus moves between outputs.

Hyprbars pins installed Hyprland 0.57.2 to
`2e03a09a92ba8b0adcd2840a69d84ffc2174b886`. Enabling it requires permission
to build or load the matching plugin, plus a review of client decorations and
fullscreen. An exact window identity is required for new title buttons.
The community minimize plugin uses a special workspace with a restore
service. An After Hours implementation needs dock/overview integration and
retention of origin through hotplug. Both features remain outside this
implementation.

Displays uses Hyprland geometry and the Wayland output-management protocol.
Relative moves and logical offsets affect positions only. Journal and arm an
independent timeout before the move. Check current topology, compositor owner
and geometry before writing. Send the affected enabled head and verify the
resulting snapshot. The tested Hyprland accepts partial heads and implements
the protocol's test call as a stub. A compositor-owned notification requests
a frame if a headless output is idle while awaiting acknowledgement. Keep,
undo and expiry share one serialized compositor-local journal. On expiry
the watchdog compares against the preview before restoring. An external layout
or topology change takes precedence.

Community Hyprland Settings at `bbf33787769a5c93ba02a8d19bd5afac43c4f9ba`
declares MIT, rewrites an owned Lua module with a backup and uses a transient
systemd timer. It requires a config include. The reviewed UI arranges a single
ordered row. NWG Display Profiles calls an external program to apply presets.
The After Hours route uses neither plugin. It opens from Guide or application
search and changes the layout of the running compositor. Wallpaper and bar
placement, modes, scale and orientation stay with their existing owners.

This boundary was revisited in [ADR 0051](0051-recoverable-minimization-and-display-layout.md).
The current beta adds an original, opt-in `after-hours/window-tools` service
and explicit position-only display persistence without installing either the
community minimizer or Hyprbars. Traditional title-bar buttons remain a
separate permission-gated task.

- [Hyprland dispatchers](https://wiki.hypr.land/0.57.0/configuring/core/dispatchers/)
- [Standalone modifier binds](https://wiki.hypr.land/configuring/core/binds/)
- [Hyprland 0.57.2 output management source](https://github.com/hyprwm/Hyprland/blob/v0.57.2/src/protocols/OutputManagement.cpp)
- [Pinned Hyprbars source](https://github.com/hyprwm/hyprland-plugins/tree/2e03a09a92ba8b0adcd2840a69d84ffc2174b886/hyprbars)
- [Noctalia launcher](https://docs.noctalia.dev/noctalia/v5.6.0/launcher/)
- [Community Hyprland Settings source](https://github.com/noctalia-dev/community-plugins/tree/bbf33787769a5c93ba02a8d19bd5afac43c4f9ba/hyprland-settings)
- [Community minimization](https://noctalia.dev/plugins/community/hyprland-minimize)
