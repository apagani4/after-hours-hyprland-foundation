# ADR 0077 — Session recovery and voluntary daily controls

Status: Functional in isolated Hyprland 0.57.2 / Noctalia 5.6.0 reviews; physical owner verification pending.

## Context

After the Noctalia supervisor exited, the recorded compositor socket refused
connections and a managed `swaync.service` restart failed. The next launch
then rejected stale cleanup because the old implementation treated any user
process inheriting three compositor environment variables as proof that the
compositor was alive. The same daily-use review found that `Super+Tab` still
called the legacy Atlas wrapper, a voluntary Super tap was suppressed during
true fullscreen, and floating clients without convenient decorations had no
discoverable native move/resize route.

The 16 December journal confirms clean SwayNC starts/stops and a non-fatal
default-configuration notice. The captured supervisor log confirms a refused
IPC connection and a failed service restart, but the available journal does
not retain the cause of that `systemctl` failure. The reason a residual
process matched the old environment-only predicate cannot be reconstructed
from today's process table; it is a plausible explanation, not a proven
historical process identity.

## Decision

Recovery identifies a compositor through the recorded per-instance IPC socket
and its `SO_PEERCRED` owner, then checks the owner UID, Hyprland executable,
PID start time and executable device/inode. A process merely inheriting the
old session environment is not enough. A live socket with a mismatched
fingerprint, a Hyprland process with a missing listener, or an unexpected
socket remains ambiguous and keeps its records. A missing socket with no
matching Hyprland owner is dead. Legacy records without the newer process
fingerprint use the socket peer and executable checks.

The unified `after-hours recover` wrapper selects current-session restore or
stale recovery by the recorded Wayland identity. Once a dead compositor is
proven, recovery removes only markers tied to that signature and preserves
locks, preferences and backups. Service restoration is a separate retryable
step: it keeps the caller's validated XDG snapshot, keeps the current Wayland
and D-Bus environment, captures real `systemctl --user` diagnostics, and
stores failed auxiliary services in `service-recovery.pending`. A partial
service failure does not retain the active-session ownership record or block a
new shell start. Ambiguous compositor identity still fails closed.

During a staged session, `Super+Tab` temporarily replaces the baseline bind
with the documented Noctalia 5.6 `panel-toggle` route for
`after-hours/ambient-instrument:spatial_overview`. Hyprland 0.57 Lua bind
handles allow removing only the owned binding, so the baseline callback can be
restored without globally unbinding the key or reloading the user's complete
configuration. The window-tools plugin re-applies that binding after
`configreloaded`. Before adding the temporary bind it checks for unowned
`Super+Tab` registrations, logs a conflict and leaves them intact. Users with
an inherited Atlas/Quickshell registration should remove or comment out that
duplicate, or update the bridge so it registers only once; requiring custom
globals in a personal `hyprland.lua` would make the portable session depend on
one host's private Lua state. Alt+Tab and Alt+Shift+Tab retain their cycle
actions.

Standalone Super remains an opt-in session action. A Super tap can open the
launcher over true fullscreen in Everyday, Ambient or Gaming; the launcher
does not unset fullscreen. Repeating Super or pressing Escape closes it and
returns focus. `--no-super-in-gaming` provides the Gaming opt-out. The closed
fullscreen state keeps the compositor's usual single-surface scanout
opportunity. An open layer requires compositing and may interrupt direct
scanout; no equal-frametime or VRR claim is made while the layer is visible.

The portable Hyprland config adds native Super+left-drag move and
Super+right-drag resize. The existing Overview remains the explicit
identity-checked path for focus, maximize/restore, minimize/recover and moving
windows between workspaces or monitors. Its select-window-then-destination
flow is kept instead of adding drag/drop with stale geometry risk. Hyprbars
remains optional Experimental: pinning its ABI to Hyprland adds rebuild work,
and titlebar behavior varies across CSD and XWayland clients.

When an exclusive Overview layer closes without an active client, focus
restoration uses the client and monitor captured from its opening IPC snapshot.
It rechecks address, PID, class, mapped state and monitor before dispatching
focus. A monitor-focus change or host-output removal while Overview is open
disables fallback. If Overview opened on an empty output, or the client now
belongs to another output, it leaves focus alone. A stale last-used window
must not steal focus from an empty workspace deliberately opened on the
current output.

## Alternatives considered

- Treat any process inheriting compositor environment values as alive:
  rejected because shells and service children inherit those values after the
  compositor exits.
- Remove all binds for `Super+Tab` with `hl.unbind`: rejected because that
  removes every matching bind and would make restoration less precise than
  removing the owned handle.
- Permanently replace the baseline Super+Tab action: rejected because the
  Overview belongs to the reversible staged session.
- Keep voluntary Super blocked in fullscreen: rejected because it prevents
  the owner from intentionally revealing shell controls. A chord remains
  distinct from the tested modifier-only tap.
- Add Hyprbars before native movement and Overview controls: rejected because
  Hyprland already provides move/resize dispatchers, while a plugin adds an
  ABI maintenance cost and CSD/XWayland compatibility surface.
- Force cleanup whenever `systemctl` cannot connect: rejected because it
  would erase evidence and could restore a service under an incorrect session.

## Validation and rollback

Validation uses `scripts/nested-review.sh` with its private runtime tree,
private D-Bus and synthetic clients. It covers a live nested compositor,
another compositor signature, inherited residual process variables, a dead
socket and reused PID, a legacy record without `caller_environment`, custom
XDG restoration, mocked partial `systemctl` stderr, idempotent retry, mode
restart interruption after restore, Super tap/chord, `configreloaded`, two
outputs, true fullscreen and native floating-window move/resize. The XWayland
fixture verifies the listening socket's creator peer and the separate child
Xwayland process identity, then exercises synthetic clicks, fullscreen,
Super/Escape and focus restoration. The socket peer is Hyprland because
Xwayland inherits the compositor-created listening descriptor; it is not the
child Xwayland PID. A Wayland CSD `set_minimized` request did not emit
Hyprland 0.57.2's `minimized>>` socket2 event in the GTK fixture, so the
service cannot catch that native button path without another API or patch.
These checks do not replace physical Rocket League, Steam/Genshin or daily
keyboard/pointer review. Overview's layout remains Experimental pending owner
feedback.

To roll back the release, use `python3 scripts/after-hours.py rollback` from
the checkout. To restore a running shell use `python3 scripts/after-hours.py
restore`. For a recovery record, `python3 scripts/after-hours.py recover`
retains ambiguous records and retries pending auxiliary services. No command
in this decision is run against the personal compositor by the nested tests.

## Backup and recovery-status follow-up

The read-only status command treats every recognized recovery record,
including `service-recovery.pending`, as pending recovery whenever the
session lock is not actively held. It lists the records and points to
`after-hours.py recover`; `doctor` reports the same state and counts special
inodes in the live `config/` and `state/` trees without reading their content.
Release profile backups omit Unix sockets, FIFOs and device nodes. If copying
a regular file fails, only the unique temporary backup directory created by
that attempt is removed; earlier backups are retained. The original I/O error
is propagated.

This favors a clear recovery gate and preserves evidence over silently
continuing with a partial backup. The unit test creates synthetic socket and
FIFO entries and injects a copy error after a partial destination write. It
checks that the earlier backup survives and the newly created partial copy is
removed. This does not exercise filesystem failure modes on every filesystem.
