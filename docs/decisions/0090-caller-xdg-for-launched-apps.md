# Caller XDG environment for launched applications

Status: Functional in isolated tests; awaiting owner verification with daily apps

## Context

After Hours runs Noctalia with private `XDG_*_HOME` roots so shell settings,
cache and state remain isolated. A child application launched from Noctalia's
launcher, dock or taskbar previously inherited those roots. The session
already records the caller's XDG environment for recovery, but that snapshot
was not used for application launches.

## Decision

The session launcher exports five `AFTER_HOURS_APP_XDG_*` values from the
original caller environment before the Noctalia child receives its private
roots. Noctalia patch 0020 applies those values at the common
`desktop_entry_launch::launchEntry` boundary. The app command runs through
`env`, receives the caller's five XDG values, and has the internal bridge
variables removed first. Noctalia itself keeps its private profile.

Patch 0020 is based on the pinned Noctalia v5.6.0 source and is added after
patches 0001–0019. Its focused native test starts a dummy DesktopEntry through
the same launch function and checks the five caller values and absence of the
bridge variable. The Guide uses `gio launch` through
`scripts/noctalia-open.sh`, outside that C++ boundary; the helper restores the
same caller values before resolving or launching its DesktopEntry and
consumes the bridge variables. A nested launcher fixture checks both paths
with ephemeral data and a synthetic app.

## Alternatives considered

- Editing individual `.desktop` files only addresses selected applications
  and misses dock, launcher and taskbar paths that use other entries.
- Clearing XDG overrides for Noctalia would lose shell isolation.
- A wrapper around a few After Hours launcher actions would not cover every
  native DesktopEntry route and would duplicate Noctalia's launch handling.

## Limits and safety

Existing single-instance applications may receive an activation request
instead of starting a new process; their already-running environment cannot
be changed by this patch. The patch controls newly spawned DesktopEntry
processes and service launch commands routed through this function. The Guide
helper covers its separate `gio launch` route. Neither path edits per-user
application entries or themes real apps globally.

## Validation and rollback

Run the C++ launch environment test and full Meson suite on a fresh replay
from pinned upstream `a5444b9a2c2bc7c1aed5c59298a268e45de14055`, then run the
launcher fixture only through `scripts/nested-review.sh` with an isolated
profile. Roll back by removing patch 0020 from the numbered series and
replaying the previous 19 patches; the session launcher bridge exports can
then be removed with the patch in the same commit.
