# Optional Hyprbars adapter patch

`0001-owner-bound-window-actions.patch` applies to the upstream Hyprbars
revision `2e03a09a92ba8b0adcd2840a69d84ffc2174b886` (BSD-3-Clause). It adds
literal `{window_address}` and `{window_pid}` substitution to configured
button commands using the decoration's owner at pointer-press time. The small
identity fields let After Hours' existing window-tools service revalidate a
target after asynchronous process startup; no window action or service is
reimplemented in Hyprbars.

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
