# ADR 0053 — Terminal-independent beta lifecycle and native profile migration

Status: Functional; isolated validation complete, owner-session adoption pending.

## Context

The private beta already used a detached supervisor, but recovery records could
remain after a compositor restart and restoration attempted to start a managed
user unit that was already active. Separately, moving a stopped beta profile to
a new private release prefix had no explicit boundary: copying a whole profile
could transfer caches, histories, clipboard material or an interrupted STUDIO
transaction, while leaving wallpaper paths pointed at an old release.

## Decision

Keep the existing detached supervisor and foreground diagnostic mode. Make
restore idempotent for managed user services by checking their current active
state before starting them. Add an explicit `recover-stale` action that accepts
only a record from a different compositor session, verifies that no process
still carries the old Wayland/runtime identity, and removes only markers whose
contents match that old signature. It never restarts services and never acts
on a record belonging to the current session.

Add an explicit `beta-stage.py migrate` action between two stopped, user-owned
private prefixes. It copies only native Noctalia `settings.toml` and
`state.toml`, validates size/ownership/TOML, backs up an existing target
profile, and rewrites only release asset paths whose exact prefix belongs to
the declared source release tree and whose relative asset exists in the target
release. Caches, histories, encrypted notification/clipboard data and an
in-flight STUDIO journal remain local to the source and are not migrated.

This preserves Noctalia Settings as the authority and does not create a second
preference writer. The official runtime, historical shell, current private
release and previous private release remain separate recovery paths.

## Alternatives

- A shell background job, `nohup` or `disown` was rejected: it leaves signal,
  logging, lease ownership and crash recovery dependent on Fish.
- A user systemd unit was not introduced: the detached launcher already owns
  the tested lifecycle and a unit would require a separate manager-environment
  handoff and recovery test.
- Copying the complete profile was rejected because it crosses private caches,
  histories and transactions and can leave absolute release asset paths stale.
- Blindly deleting recovery markers was rejected. The stale path requires a
  different session identity and a scan for live processes before cleanup.

## Validation and rollback

`tests/fixtures/session_recovery.py` passes detached start/stop, duplicate
rejection, runtime and supervisor loss, stale PID refusal, later-edit
preservation and idempotent restore. `tests/fixtures/stale_recovery_review.py`
passes verified dead-session cleanup inside the nested compositor without
service actions. `tests/fixtures/profile_migration_review.py` passes exact
release-path migration, target backup, cache exclusion and active-source
rejection. `tests/validate.sh`, Python compilation and shell syntax checks
pass.

To roll back the code, use the previous local commit or activate the previous
staged release. To undo a migration, stop the target profile and restore the
timestamped directory under its `backups/` path; the migration does not delete
the source profile.
