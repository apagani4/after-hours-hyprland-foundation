# Local staging for private review

This procedure stages a release from the current After Hours checkout and a
locally audited Noctalia release build. It checks the current Hyprland, tool
availability, executable digest and architecture, linked libraries, the
pinned source and patch series, and both asset trees. It runs without a
package manager. The initial configuration is applied on the first start.
The opt-in supervisor keeps the previous shell and services recoverable.

Run the commands from the experimental checkout in Fish. Choose the build
you have audited with `scripts/noctalia-build.py audit` and saved as
`after-hours-manifest.json` in the build directory.

The audit manifest binds the executable and assets to an exact After Hours
revision as well as the Noctalia source and patch series. By default, staging
requires that revision to match the checkout's `HEAD`. If deliberately
planning an older, already-reviewed source revision, pass its full hash with
`--revision`; the preflight then checks that exact Git tree and fails closed
when the manifest belongs to a different revision. Do not edit the manifest
to bypass this provenance check.

```fish
set ah_state ~/.local/state
if set -q XDG_STATE_HOME
    set ah_state "$XDG_STATE_HOME"
end
set ah_build "$ah_state/after-hours/runtime-development/noctalia-v5.6.0/build/desktop-capabilities-15-release"
python3 scripts/after-hours.py install --build "$ah_build" --appearance viaduct
python3 scripts/after-hours.py start
```

`install` is the consolidated release operation: it preflights the audited
artifact, stages it when absent, backs up the stopped private profile and
selects the new `current` release atomically. It is idempotent for an already
staged identity. `update` is an explicit alias. The lower-level `plan`,
`stage` and `activate` commands remain available for diagnostics and are not a
second persistence system. The wrapper resolves `beta-stage.py` from the
checkout, so a build-directory name is only needed for the audited `--build`
argument.

The mutable `current` and `previous` selections are reported by
`python3 scripts/after-hours.py status`; do not infer them from this procedure
or a historical report. The current candidate uses Noctalia v5.6.0 with the
fixed fifteen-patch series. Staging never changes the personal-session runtime
or adds a login entry.

After readiness, `start` returns to the Fish prompt. Closing Fish or its
window leaves After Hours running. The staging command enables the opt-in
standalone Super launcher by default when no conflicting Super bind exists;
pass `--no-super` to leave Super untouched. The direct
`scripts/noctalia-session.sh private-alpha` command remains explicit and does
not add Super unless `--super-launcher` is supplied. Add `--app-colors` to give
new Kitty and Alacritty windows launched from Guide the current palette. Use
`--mode gaming` for the gaming policy. Use `--no-super-in-gaming` to keep the
voluntary Super tap disabled only in Gaming mode. During the staged session,
Super+Tab temporarily opens the current Overview and restore reinstates the
baseline bind. `start --foreground` stays in the
terminal for diagnostics and also works with the earlier staged beta releases.
Use Ctrl-C in that mode.

For floating windows without a useful titlebar, hold Super and drag with the
left mouse button to move or the right button to resize. Guide → Windows →
Overview exposes the explicit **Move…**, **Maximize/Restore** and **Minimize**
actions; the Minimized windows panel restores them. Overview asks for a fresh
destination after selecting a window, including destinations on another
monitor.

Recover from a terminal in the same Hyprland session.

```fish
python3 scripts/after-hours.py restore
```

The profile keeps `supervisor.log` and `noctalia.log`. Use `status` for progress
and log paths. A compositor reload clears the temporary Super binds; the
current runtime reapplies them on its verified reload event only when the
session was explicitly started with Super enabled. To reapply them after an
older release, restore and start After Hours.

For a single recovery route, use `recover` from the checkout. It restores a
record for this compositor or checks the recorded IPC socket owner before
cleaning a stale session. If the socket, process identity or record is
ambiguous, it keeps the recovery markers and lock for inspection. Recovery
restores managed services when possible; a partial `systemctl --user` failure
shows its stderr, is saved for retry, and does not block a later shell start.
The retry uses the recorded caller XDG paths while retaining the current
Wayland and D-Bus session.

```fish
python3 scripts/after-hours.py recover
```

The lower-level `recover-stale` remains available for diagnostics. Neither
recovery route terminates a compositor or deletes backups. Do not retry from a
different profile or release prefix.

To move native Noctalia preferences from one stopped private profile to a new
staged prefix, use the explicit migration command. It backs up an existing
target profile, validates TOML, rewrites only asset paths belonging to a
release directory in the declared source prefix, and copies only native
`settings.toml` and `state.toml`. Caches, histories, clipboard data and an
in-flight STUDIO transaction are intentionally excluded.

```fish
set old_root "$HOME/.local/share/after-hours/private-beta"
set old_profile "$HOME/.local/state/after-hours/private-beta-session"
set new_root "$HOME/.local/share/after-hours/private-beta-next"
set new_profile "$HOME/.local/state/after-hours/private-beta-next-session"
./scripts/beta-stage.py migrate --root $new_root --profile $new_profile \
    --from-profile $old_profile --source-root $old_root
```

Both profiles must be stopped. If the source record is still active, the
operation fails closed and leaves the target unchanged apart from a possible
pre-existing backup. Migration never writes the main Hyprland configuration.

Open **Organizar pantallas** from the launcher or **Pantallas** from Guide.
Choose the screen, the reference screen, a side and a logical edge offset.
Preview and use **Conservar** within 15 seconds or **Restaurar** immediately.
**Deshacer disposición** undoes a kept change while the preview geometry still
matches. **Guardar disposición** stores an explicit position-only arrangement
under the isolated After Hours state, and **Previsualizar guardada** applies it
through the same 15-second confirmation watchdog. It is never applied
automatically at login, and a changed connector, mode, scale, transform or
refresh rate makes the saved arrangement unavailable rather than guessing.
The panel also exposes a selected screen's supported mode, fractional scale
and orientation as a separate preview. The native path uses the session's
`hl.monitor` API, checks the exact post-apply monitor snapshot, rejects
overlap and unsupported modes, and attempts rollback if the compositor
rejects a partial update. It is never applied automatically at login.
Workspace assignment remains read-only because the current runtime does not
expose a safe transactional assignment API. An unavailable saved mode or
changed connector makes the arrangement unavailable rather than guessing.

The optional **Ventanas minimizadas** widget is provided by the original
`after-hours/window-tools` plugin. It moves a selected window to a private
special workspace, retains a bounded origin record and restores by exact
address plus PID. Open its panel from Guide or the widget, use **Restore
window** or **Restore all**, and treat it as Functional/Experimental until the
owner reviews the interaction in person. It is not a title-bar implementation
and does not claim tiled-geometry restoration after topology changes.

The staging prefix uses XDG data. The profile uses XDG state. `--root` and
`--profile` allow disposable tests. Keep the same arguments across
commands. The release identity uses both the project revision and the
runtime digest. After staging a newer checkout, restore the active
session and activate the new release. Activation saves the existing
configuration and state under the private beta profile's `backups/`. It
keeps the existing native Settings, widgets, favorites and appearance.
Select another initial appearance only for a new profile.

When staging an older revision for rollback or comparison, the manager resolves
its fixed project-content allowlist against that exact Git tree before calling
git-archive. Paths added in later releases are omitted from the older payload;
the selected revision must still contain the Noctalia session launcher and
integration. This keeps release contents tied to their source commit without
making older rollback candidates unstageable.

```fish
python3 scripts/after-hours.py status
python3 scripts/after-hours.py rollback
python3 scripts/after-hours.py start
```

While the staged session is running, choose another behavior mode from
**Desktop tools**, or use the same guarded transition from Fish:

```fish
python3 scripts/after-hours.py restart-mode --mode ambient
python3 scripts/after-hours.py status
```

Choose `everyday`, `ambient` or `gaming`. The manager verifies that the
recorded Noctalia process is the selected release and belongs to the current
Wayland/Hyprland session and private profile. It then restores the previous
shell, waits for the old supervisor to release its locks and starts the chosen
mode detached. It preserves the saved Noctalia profile, widget layout,
favorites, app-color opt-in and Super-launcher opt-in. The mode selector does
not write a new preference database; a later plain `start` defaults to
`everyday`.

At session capture, the launcher records the caller's XDG config, state, data,
cache and data-search paths in the mode-600 recovery record. Noctalia replaces
its child XDG homes with the private profile, so recovery and a mode restart
must explicitly restore the saved caller paths before relaunching the prior
shell or its services. Runtime, Wayland and compositor identity variables are
kept bound to the active session and are not restored from that snapshot.
Older recovery records without this field retain their previous behavior;
they cannot use the new mode-restart route until the session is started again.

The transition is single-instance and writes its latest result to the private
profile's `mode-restart.log`; `status` prints that log path. If startup fails,
the existing session-recovery path restores the prior shell. `restart-mode`
is rejected from a source-only Noctalia session, a different compositor, a
different profile or a runtime other than the selected staged release. It is
not a mode toggle for the historical shell.

`remove RELEASE` removes a staged inactive release
whose files match the staged manifest. The current and previous links stay
available. An active profile's referenced asset prevents removal of its
release. Preferences are stored separately and survive removal. A
modified release is left in place for inspection. Use `plan` to check a
proposed version before writing anything. The staging tool neither enables
a user service nor edits a login configuration.

Each new staged release includes its `after-hours.py` entry point and the
adjacent `beta-stage.py` implementation. From the selected release these can
inspect status, start or restore the session, and perform local rollback
operations using the same XDG release and profile paths. `plan`, `stage`,
`install` and `update` require the source checkout and an audited build; the
packaged manager states this boundary explicitly because an extracted release
has no Git history with which to verify a new artifact. Older rollback
releases may predate the wrapper and remain managed from the checkout.

## Compatibility and rights

| Platform | Status |
| --- | --- |
| Verified | CachyOS x86-64, generic-CPU Noctalia 5.6.0 build, Hyprland 0.57.2, Aquamarine 0.16.0 and the host's matching shared libraries |
| Expected, not validated | Arch Linux x86-64 with Hyprland 0.57.x and the build/runtime dependencies documented here |
| Unsupported by this candidate | Hyprland versions outside 0.57.x and Noctalia versions outside 5.6.x are rejected by the current preflight |
| Unknown | Other distributions, aarch64 and other compositor/graphics-library combinations |
| Recovery only | CachyOS Noctalia 5.6.0-2.1 is retained separately; its package uses x86_64_v4 |

This matrix describes the limits of the current validation, not a promise of
cross-distribution compatibility. The release manager checks the build's ELF
architecture, locally linked libraries, required tools and Hyprland 0.57
version on the machine where it runs. The current successful install/stage
path is a user-owned XDG prefix on CachyOS; it has not yet been repeated from a
clean Arch installation or a different distribution. A generic-CPU build
avoids `-march=native`, but still links to the target system's Qt, Wayland,
graphics and other shared libraries. The extracted official CachyOS fallback
is separately optimized for x86_64_v4 and must not be used as evidence of
portable deployment.

The next portability gate is a clean, non-privileged Arch session with the
documented dependencies, followed by another distribution only if its
Hyprland/Lua API and linked libraries can be tested. No package installer or
system-wide unit is provided. A public or redistributable release also remains
blocked on an explicit project-wide license grant and a per-resource rights
review; the private beta stage does not grant those rights.

Disabling native optimizations removes the build's native-CPU requirement.
The binary still depends on the target dynamic libraries. Build locally
for another platform. Compiler and Meson are development dependencies
only. A Wayland/Hyprland session and the linked services and libraries are
needed at runtime. Notifications, audio and peripherals depend on the
components available to that session.

The local payload retains Noctalia's MIT notice and the embedded
dependency notices for Luau/Lua, fzy, Wuffs, Material Color Utilities and
Tabler. No site or publication uses this payload. The artwork source files
retain NASA Observatory provenance and the generated Viaduct record. The
plugin manifest declares MIT for Ambient Instrument. The project root has
no explicit project-wide license grant. A distribution decision needs the
owner's grant and a review of every redistributed dependency and asset.
