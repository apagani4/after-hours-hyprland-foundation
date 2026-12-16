# ADR 0076 — Safe behavior-mode switching in the private beta

Status: Functional in isolated release tests; owner review pending.

## Context

The candidate already had everyday, ambient and gaming behavior, but the
running session could not switch between them from its everyday control
surface. Starting a second mode manually required restoring the shell and
remembering the staged manager command. A shell background job would make
terminal lifetime, duplicate starts, logging and recovery ambiguous.

## Decision

Expose the three existing modes in the After Hours Desktop Tools panel only
when it is running from a staged private release. Applying a different mode
calls the packaged manager with a fixed argument vector. The manager verifies
the private recovery record, exact compositor environment, profile path, PID
start time and executable device/inode before scheduling a detached restart.
It serializes transitions with a private lock, restores the existing shell,
waits for the supervisor to exit, then uses the existing detached start and
recovery mechanism. A bounded private log records the most recent attempt.

This changes session behavior without adding a competing settings writer.
Favorites, widgets and native Noctalia Settings remain authoritative and are
preserved. App-color and standalone-Super opt-ins are carried from the active
runtime environment. The mode is session-scoped: the normal next `start`
defaults to Everyday.

The session guard snapshots only the caller's XDG config/state/data/cache
homes and data search path before Noctalia receives its private XDG values.
Recovery subprocesses restore those values while retaining the current
Wayland, runtime-directory and compositor identity. A mode transition refuses
records that do not contain a validated caller snapshot, rather than inheriting
Noctalia's private profile as the historical shell's environment.

## Alternatives considered

- Ask the user to restore and rerun a command manually: rejected for the
  everyday route; it duplicates release-manager knowledge in the UI.
- Start the new shell as a background child: rejected because the old
  supervisor owns the session lease and recovery. The manager must restore
  and wait before another start.
- Add a persistent mode preference: rejected; that would create a second
  authority next to the explicit start command and native settings.
- Use a transient systemd user unit: rejected for this bounded operation; the
  existing detached supervisor already supplies logging, single-instance
  locks and recovery without a new unit lifecycle.

## Validation and rollback

The isolated staged-release fixture switches through all three modes. It
checks a new runtime PID/start identity each time, the gaming dock exclusive
zone, and retained dock favorites and icon size. The packaged Desktop Tools
selector is pointer-tested in the nested compositor. A test exposed that
Noctalia's private XDG environment could leak into recovery subprocesses; the
session record now preserves caller XDG paths and the detached mode worker
restores them before recovery/restart. Final validation of this fix is tracked
with the current private-alpha review. The owner has not reviewed this UI in a
physical session.

To roll back, restore the previous release with
`python3 scripts/after-hours.py rollback`, or restore the active shell with
`python3 scripts/after-hours.py restore`. The existing staged manager remains
the recovery path if the optional selector is unavailable.
