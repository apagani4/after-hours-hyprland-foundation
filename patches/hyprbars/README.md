# Optional Hyprbars adapter patch

`0001-owner-bound-window-actions.patch` applies to the upstream Hyprbars
revision `2e03a09a92ba8b0adcd2840a69d84ffc2174b886` (BSD-3-Clause). It adds
literal `{window_address}`, `{window_pid}` and `{window_maximized}` substitution
to configured button commands using the decoration's owner and maximized state
at pointer-press time. The identity fields let After Hours' existing
window-tools service revalidate a target after asynchronous process startup;
the state token lets it choose an idempotent maximize or restore operation if
focus changes before dispatch. No window action or service is reimplemented in
Hyprbars.

This patch is an optional isolated experiment, not part of the default beta
runtime. Build against the exact installed Hyprland ABI and load only in the
verified nested-review compositor. Do not copy the plugin into a personal
compositor's plugin path or enable it at login. Rebuild for each Hyprland ABI.

Build from a clean upstream archive with the upstream Makefile:

```sh
make CXX=c++
```

The local build requires the already installed C++23 compiler, `pkg-config`,
Hyprland development headers, and the upstream Makefile's pkg-config modules
(`pixman-1`, `libdrm`, `hyprland`, `libinput`, `libudev`, `wayland-server`,
`xkbcommon`). It does not install or modify system files.
