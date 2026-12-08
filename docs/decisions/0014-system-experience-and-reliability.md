# ADR 0014 — System experience and reliability

## Status

Implemented as a reversible Phase 12 hypothesis. Session activation remains
opt-in and the visual direction is not owner-approved as final.

## Context

After Hours has a working Quickshell shell, but locking, idle policy and
service lifetime were not yet represented in the distributable architecture.
The host already uses UWSM and systemd user services. The installed Quickshell
package also has an unresolved Qt private-API build/runtime mismatch.

## Decisions

### Hyprlock owns authentication

The project uses the installed Hyprlock package as the primary locker. It is
independent from Quickshell, delegates authentication to PAM, and can render a
custom multi-monitor-safe composition without exposing password state to the
shell. The distributed config disables screencopy backgrounds and uses an
explicit redistributable image path; it therefore does not reveal the last
application frame or private notifications.

Quickshell `WlSessionLock` was considered for a deeper artistic integration.
Its Wayland session-lock protocol is real and expressive, but the Quickshell
documentation warns that destroying the lock incorrectly can leave the session
covered and unusable. Coupling the authentication boundary to a pre-1.0 shell
with an unresolved Qt mismatch is not justified yet. It remains a future
experimental path, not the production lock path.

### Hypridle owns inactivity orchestration

Hypridle is configured with conservative defaults: lock after 900 seconds and
turn displays off after 1200 seconds, with no forced suspend. D-Bus, systemd
and Wayland inhibitors are not ignored. `inhibit_sleep = 3` is used when
locking before suspend is enabled so logind waits for a real lock event.

The generated file contains only a fixed command vocabulary. Preferences can
select validated booleans and bounded delays; they cannot inject commands.
Rendering backs up the previous file under the XDG state directory and writes
atomically.

### UWSM and systemd remain the session owner

After Hours ships optional user units attached to `graphical-session.target`.
They are not enabled by the installer and are not installed into GNOME or
Plasma autostart. The units start Quickshell and Hypridle only in a Wayland
session, use `%h` and XDG paths, and are stopped with the graphical session.
The existing shell-mode script remains the explicit Quickshell/Waybar switch.

UWSM alternatives were considered: direct `exec-once`, ad-hoc background
processes and replacing the login method. Direct process management would
duplicate ownership and make recovery less predictable; changing the login
method is outside scope. Attaching optional services to systemd's graphical
session is the smallest reversible integration.

### Session surface

The native `SESSION` surface is a command surface, not a fake lock screen. It
offers immediate locking through `loginctl lock-session`, aggregate inhibitor
count without storing inhibitor names, and double-confirmed suspend, logout,
restart and poweroff actions. No disruptive action is executed during this
phase's validation.

## Qt / Quickshell finding

Local checks confirm:

- `cachyos-extra-znver4/quickshell 0.3.2-1.1`, build date 2026-10-08;
- `qt6-base 6.12.1-1` and runtime 6.12.1;
- `quickshell --private-check-compat` exits 1 with the 6.12.0/6.12.1 warning;
- `pacman -Qkk quickshell` reports 123 files, 0 altered.

The official CachyOS issue #664 requests a rebuild of `0.3.2-1.1` against
Qt 6.12.1. Arch Extra offers `quickshell 0.3.2-1`, but it is a separate
`x86_64` package with a different packager and does not remove the need to
align the actual installed artifact. No package was replaced.

The Arch packaging repository was inspected at revision
`341378af3c7a59abd642842b61a2831f89220ae9`, with source checksum
`f14115a73c9fff6aa6399f924b632e88c3ce2cead2657f814a7825341f35baad`.
The PKGBUILD requires build dependencies not currently installed (`cmake`,
`ninja`, `cli11`, `vulkan-headers` were not all available). A local build is
therefore prepared but not started, because installing build dependencies and
replacing `/usr/bin/qs` need explicit owner authorization.

Recommended authorized procedure:

```sh
mkdir -p "$HOME/src/after-hours-quickshell"
git clone https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell.git \
  "$HOME/src/after-hours-quickshell"
cd "$HOME/src/after-hours-quickshell"
git checkout 341378af3c7a59abd642842b61a2831f89220ae9
sha256sum PKGBUILD
sed -n '1,220p' PKGBUILD
makepkg --verifysource
makepkg --cleanbuild --syncdeps --clean
sudo pacman -U --needed ./quickshell-0.3.2-*.pkg.tar.zst
quickshell --private-check-compat
```

The owner should inspect the PKGBUILD and source checksum before `makepkg`.
`--syncdeps` may install build dependencies; the final `pacman -U` replaces
only Quickshell. Preserve the currently installed package with
`pacman -Q quickshell` and the downloaded package cache before the sudo step.
If the rebuild fails or a later repository update is preferred, remove the
local package only through the normal pacman transaction and install the
repository build after a complete, coherent system update; do not downgrade
Qt or perform a partial update. After replacement, rerun the compatibility
check and the PipeWire, Atlas and Listening Room smoke tests.

## Consequences and limits

The lock and idle policies are real but not enabled by this commit. The
Hyprlock config has not been run in the live session because doing so would
lock the owner's desktop and require an interactive password. The owner must
perform the first lock/unlock test in person. The live QML shell remains
subject to the Qt warning until the package is rebuilt.

## References

- [Hyprlock documentation](https://wiki.hypr.land/hypr-ecosystem/user/hyprlock/)
- [Hypridle documentation](https://wiki.hypr.land/hypr-ecosystem/user/hypridle/)
- [Quickshell WlSessionLock](https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland/WlSessionLock/)
- [UWSM](https://github.com/Vladimir-csp/uwsm)
- [Arch Quickshell package](https://archlinux.org/packages/extra/x86_64/quickshell/)
- [CachyOS rebuild request #664](https://github.com/CachyOS/distribution/issues/664)
- [Pinned Arch packaging source](https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell)
