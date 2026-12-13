# ADR 0047 — Scope session recovery to verified owners

**Functional on the private compositor. Experimental for live handover.**

The previous supervisor used process-name searches, a bare PID, and the
historical mode switcher. Those operations can cross displays and restart
components that were absent. Filtering by UID alone has the same problem.
Retain the opt-in foreground launcher and add one-shot ownership checks.
A system service or a second shell supervisor would add a second lifecycle.

- Bind a record to runtime directory, display and compositor signature.
  Verify the executable device/inode, start tick, UID and Noctalia state
  root before signalling via pidfd. The IPC listener must belong to the
  same process. Never force kill an unresponsive or mismatched process.
- Hand over only recognized After Hours units, repo-backed processes and
  managed SwayNC on that display. Unknown peers cause a safe stop. Nested
  reviews forbid systemd operations and any handover of host processes.
  A separate stop lock serializes SIGTERM. The foreground supervisor
  restores on exit. Explicit restore also handles a lost supervisor.
- Use [Hyprland's typed Lua values](https://wiki.hypr.land/0.57.0/configuring/core/advanced-configuration/lua-utilities/)
  for the nine appearance options. Text output truncates angles and the old
  parser dropped three gap values. Retain the snapshot in the current Lua
  VM and a recovery marker on disk. A later user edit wins. A compositor
  reload replaces the VM and its configuration. Never replay a stale
  snapshot from another compositor.
- Resolve Meson assets through that binary's build metadata. Installed
  packages supply a merged asset tree. New registrations pin the hash on
  line two. Legacy one-line registrations still work. Application launches
  inherit the experimental XDG profile. Restoration keeps the original XDG
  environment. Default favorites belong under dock, below Settings.
  Applying a seed explicitly can schedule a background once. Restarting
  does not reapply wallpaper over the user's choice.

Run `scripts/nested-review.sh -- python3 tests/fixtures/session_recovery.py
PATCHED OFFICIAL`. The two-output fixture checks duplicate rejection,
Settings, PID and binary mismatch, asymmetric gaps, three colors, shadow
off, an intervening edit, repeated recovery, runtime and supervisor loss.
It cannot attest to a handover of live user services. Finish an older
session with its matching launcher before changing versions. Keep that
checkout and its registrations for rollback.
