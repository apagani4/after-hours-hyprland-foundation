# Runtime dependencies

## Primary shell

- `quickshell` `0.3.2` or a later compatible release from the official Arch
  Linux or CachyOS repositories.
- The official package pulls the required Qt6, Wayland, PipeWire, PAM,
  polkit, Mesa and graphics libraries as package dependencies.

## Existing session services

- Hyprland `0.57.2` or a compatible version with Lua configuration support.
- UWSM is preferred when the host already uses it; this project does not
  replace the login method.
- PipeWire/WirePlumber and NetworkManager for the native bindings.
- SwayNC for the existing notification daemon.

## Optional utilities and fallback

- Waybar for recovery mode.
- `pavucontrol` for the external audio mixer action.
- `grim` and the existing screenshot/clipboard utilities supplied by the host.
- A terminal and file manager remain user choices and are not hard-coded into
  the distributable shell.

AGS/Astal and Eww were not added. No exact package candidates were available
in the configured official repositories during this phase, and installing AUR
or source-build dependency stacks would not improve the selected architecture.
