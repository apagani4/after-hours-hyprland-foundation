# Phase 12 audit — system experience and reliability

## Scope

This phase adds the session boundary around the existing shell: a real
Hyprlock configuration, conservative Hypridle policy, validated session
preferences, an opt-in systemd/UWSM integration and a native SESSION command
surface. The shell's existing media, PipeWire, Atlas, SwayNC and fallback
paths remain in place.

The artistic direction remains provisional. The owner-provided
`direccion-artistica.md` reference was read completely from its private
reference location and is not copied into the distributable repository.

## Implemented

- Added `config/hypr/hyprlock.conf` with an explicit After Hours lock
  composition, no screenshot background, no custom authentication code and no
  private desktop content on the lock surface.
- Added `config/hypr/hypridle.conf` with 15-minute lock, 20-minute display-off,
  no forced suspend and inhibitor-respecting settings.
- Added schema 6 session preferences with bounded delays, migration from the
  previous schema and STUDIO controls for lock, display-off and pre-suspend
  behaviour.
- Added `scripts/session-config.sh`, which renders a fixed hypridle command
  vocabulary, backs up an existing generated file and writes atomically.
- Added `SessionDeck.qml`, a functional command surface with immediate lock,
  aggregate inhibitor count and two-step confirmation for disruptive actions.
  It does not imitate a lock screen and it never handles passwords.
- Added an explicit session icon and IPC target to the bar/shell.
- Added optional `after-hours-quickshell.service` and
  `after-hours-hypridle.service` units attached to `graphical-session.target`.
  The installer copies them only with `--session` and never enables them.
- Extended installer/rollback support for session configs, units, background
  assets and the `after-hours-session` helper.

## Architectural findings

Hyprlock was selected over Quickshell `WlSessionLock` for the first real
locker. Both use a real Wayland session-lock mechanism, but Hyprlock gives the
authentication boundary an independent process and is already installed and
signed by CachyOS. Quickshell's documentation warns that destroying a
`WlSessionLock` incorrectly can leave the session covered and unusable; the
Qt mismatch makes this coupling less appropriate for the first production
locker.

Hypridle was selected over ad-hoc timers because it integrates with logind and
honours D-Bus, systemd and Wayland inhibitors. UWSM remains the compositor
session owner. The new units are optional, are not GNOME/KDE autostart, and do
not replace the current login path or fallback switch.

The session menu uses a local aggregate inhibitor count. It intentionally does
not retain inhibitor process names, command lines or application content.

## Qt / Quickshell investigation

Local package evidence:

- `quickshell 0.3.2-1.1` from `cachyos-extra-znver4`, x86_64_v4, built
  2026-10-08, packaged by CachyOS.
- `qt6-base 6.12.1-1`; runtime libraries are 6.12.1.
- `quickshell --private-check-compat` exits 1 and reports build Qt 6.12.0
  versus runtime Qt 6.12.1.
- `pacman -Qkk quickshell`: 123 files, 0 altered.
- Arch candidate: `extra/quickshell 0.3.2-1`, x86_64, built 2026-10-08,
  packaged by Caleb Maclennan. It is not the installed CachyOS artifact.
- The pinned Arch packaging checkout is revision
  `341378af3c7a59abd642842b61a2831f89220ae9`; its PKGBUILD source checksum is
  `f14115a73c9fff6aa6399f924b632e88c3ce2cead2657f814a7825341f35baad`.
- The official CachyOS rebuild request is issue #664 and remains open at the
  time of this audit.

No package was installed, downgraded or replaced. Build dependencies were not
installed and a local compilation was not started. The exact owner-authorized
procedure and recovery limits are recorded in
[`docs/decisions/0014-system-experience-and-reliability.md`](../decisions/0014-system-experience-and-reliability.md).

## Validation

- `bash -n` passed for the new and modified shell scripts.
- `luac -p config/hypr/hyprland.lua` passed.
- `jq empty config/personal/preferences.example.json` passed.
- `git diff --check` passed.
- `tests/validate.sh` passed repository hygiene checks before final commit.
- `systemd-analyze verify` parsed the unit structure; it reported that the
  optional user-installed `~/.local/bin/after-hours-session` is not present in
  the current live session, as expected because `--session` was not applied.
- `scripts/session-config.sh render --dry-run` produced the expected fixed
  900/1200-second policy from defaults.
- `hypridle --config` accepted the generated policy and connected to the live
  Wayland compositor for a three-second smoke interval. The process exited
  only because the bounded test timeout ended it; no lock or display-off
  action was reached.
- Quickshell reloaded the new QML with `Configuration Loaded`; after the
  expected first file-watch delay, no current QML error, binding loop or crash
  remained in the log.
- Six repeated Everyday/SESSION open-close cycles initially exposed a Loader
  incubation warning under an intentionally aggressive 250 ms cadence. The
  Loader now clears `sourceComponent` while closed and creates surfaces
  synchronously. Six repeat cycles at a 450 ms cadence completed with no new
  warning, one Quickshell process and no crash.
- The SESSION surface was opened through the existing IPC handler on the
  focused output and captured at the native 1920×1080 test resolution. The
  evidence is
  `/tmp/after-hours-previews/phase-12/session-surface.png` and was visually
  inspected. It is a real QML surface, not a static mockup.
- The surface showed an aggregate inhibitor count of 03 while open; no
  inhibitor names or application content were copied to shell state.
- `hyprctl configerrors` was empty after reload. Both configured outputs
  retained their existing refresh modes and VRR-disabled state.
- No duplicate Quickshell, Waybar, Hypridle or Hyprlock service was started.

## Owner-only manual checklist

The following cannot be honestly validated by automation in this session:

1. Review the installed Hyprlock background path and run
   `hyprlock --config ~/.config/hypr/hyprlock.conf --no-fade-in` while seated
   at the machine. Confirm both monitors are covered and unlock using the
   normal password without telling After Hours the password.
2. Verify that a failed authentication attempt resets the field and that a
   successful unlock restores the desktop. If anything fails, use the existing
   TTY/Plasma Login Manager recovery path; do not modify PAM.
3. Before enabling the optional units, stop the current foreground shell and
   Waybar fallback, install with a timestamped backup, run
   `systemctl --user daemon-reload`, then start only Hypridle first. Confirm
   `systemctl --user status` shows one instance.
4. Test the SESSION surface with pointer and keyboard focus. Press Lock Now
   only when prepared to unlock; do not test poweroff/reboot/suspend actions
   without an explicit decision.
5. Test an application idle inhibitor and confirm Hypridle does not lock while
   the inhibitor is active. Restore the original idle policy after testing.

No password was requested, entered, logged or captured by this phase.

## Performance and stability

No production performance claim is made. The shell process was not replaced,
and the new session surface is demand-loaded. `/proc/<pid>/smaps_rollup` and
process tick deltas were sampled from the existing long-lived Quickshell
process; PSS is more informative than RSS but still includes shared Qt/QML
pages attributed proportionally.

| State | RSS KiB | PSS KiB | CPU delta over 2 s |
|---|---:|---:|---:|
| Closed (three samples) | 417048, 417048, 417052 | 310808, 310811, 310806 | 0.500%, 0.500%, 0.000% |
| SESSION open (three samples) | 431860, 428692, 427016 | 323519, 320349, 318675 | 0.500%, 0.000%, 1.000% |
| After six open/close cycles | 410244 | 302816 | 0.500% |

The sample is process-level, short and not a gaming test. It does not
attribute GPU/VRAM usage and cannot establish a performance improvement. The
optional Hypridle daemon was run only for a three-second connectivity smoke
test; no long-lived service was enabled. The Qt private-API mismatch remains a
production-stability limitation.

## Privacy and rollback

The lock config disables screencopy and uses a redistributable background path.
The session surface stores only an inhibitor count. No notification bodies,
passwords, window screenshots, clipboard contents, logs or host snapshots
were added to the repository.

To roll back source work, return to parent commit `c8e3a54`. To roll back a
future `scripts/install.sh --session`, use the timestamped backup selected by
`scripts/rollback.sh`; disable any optional user units first. The current live
session was not replaced, and its Quickshell/Waybar fallback remains
available.

An isolated XDG installation test with `--shell --tools --session` restored all
session configs, units, assets and the helper successfully through the paired
rollback script. The real live XDG configuration was not changed by that
test.

## References

- [Hyprlock documentation](https://wiki.hypr.land/hypr-ecosystem/user/hyprlock/)
- [Hypridle documentation](https://wiki.hypr.land/hypr-ecosystem/user/hypridle/)
- [Quickshell WlSessionLock](https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland/WlSessionLock/)
- [UWSM](https://github.com/Vladimir-csp/uwsm)
- [Arch Quickshell package](https://archlinux.org/packages/extra/x86_64/quickshell/)
- [CachyOS rebuild request #664](https://github.com/CachyOS/distribution/issues/664)
