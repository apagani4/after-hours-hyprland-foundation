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
- `playerctl` is useful for external testing, but is not a runtime dependency;
  the shell uses Quickshell's native MPRIS service.
- `hyprpaper` for the optional original background helper. The helper also
  requires `jq` to order active monitors dynamically; it does not persist
  monitor names in the repository.
- `grim` and the existing screenshot/clipboard utilities supplied by the host.
- A terminal and file manager remain user choices and are not hard-coded into
  the distributable shell.

AGS/Astal and Eww were not added. No exact package candidates were available
in the configured official repositories during this phase, and installing AUR
or source-build dependency stacks would not improve the selected architecture.

## Phase 04 desktop profiles

- Kitty is an optional terminal profile. It is copied only with
  `scripts/install.sh --desktop`; the user's terminal choice remains portable
  configuration, not a hard-coded shell dependency.
- SwayNC is reused as the notification daemon. The project supplies a scoped
  JSON/CSS profile rather than replacing the daemon or changing a global GTK
  theme.
- Fastfetch is an optional presentation profile and does not participate in
  shell runtime logic.
- No global Qt or GTK theme was changed. That avoids coupling GNOME and KDE to
  this project and keeps the desktop profile reversible.

## Asset build tools

- `rsvg-convert` is only needed when regenerating the checked-in PNG exports
  from the original SVG background sources. It is not a runtime dependency.

## Preferences

The shell uses Quickshell `FileView` with atomic text writes for one small
versioned JSON document. No additional configuration framework or daemon is
introduced. `jq` remains the only helper needed by the background script to
read the selected background set and order monitors. QtQuick.Dialogs is already
provided by the installed Qt6 declarative package and is used only for local
image/profile file selection.

## Phase 08 design surfaces

The component gallery, custom controls, Atlas overview and system tray use
QtQuick and Quickshell modules already present in the installed package. Atlas
uses `Quickshell.Hyprland`/Wayland toplevel metadata and activation; it does
not add screencopy, thumbnail or portal dependencies. The tray uses
`Quickshell.Services.SystemTray` and remains conditional when no tray item is
published. No font file, icon pack, framework or daemon was installed for
this phase; the controls use portable system font names with fallback.

## Phase 09 spatial surfaces

The geometry-first Atlas path continues to use only the installed Quickshell
Hyprland and Wayland modules. Optional previews use the package's
`Quickshell.Wayland.ScreencopyView` bridge and the `wayland` handle exposed by
Hyprland toplevels; this is not a new package or daemon. The implementation
sets `live: false`, keeps the frame in memory, and creates the view only while
Atlas is open and previews are explicitly enabled. The preview path is
therefore a capability-sensitive opt-in, not a runtime requirement.

The relevant API contracts are documented by Quickshell's
[Hyprland](https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/Hyprland/),
[HyprlandToplevel](https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/HyprlandToplevel/),
[HyprlandWorkspace](https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/HyprlandWorkspace/),
[Toplevel](https://quickshell.org/docs/v0.3.1/types/Quickshell.Wayland/Toplevel/)
and [ScreencopyView](https://quickshell.org/docs/v0.3.1/types/Quickshell.Wayland/ScreencopyView/)
references. The installed package still reports the Qt 6.12.0 build versus
6.12.1 runtime warning; no partial upgrade or downgrade was performed.

## Phase 10 sound surfaces

Listening Room uses the installed
[MprisPlayer](https://quickshell.org/docs/v0.3.0/types/Quickshell.Services.Mpris/MprisPlayer/)
API for metadata, transport capabilities, position and seeking. MIX uses the
native [PwNode](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire/PwNode/)
and [PwNodePeakMonitor](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pipewire/PwNodePeakMonitor/)
interfaces. The peak monitor is enabled only while a visible surface requests
it; it is not a permanent daemon and does not capture the microphone.

`cava` is available as an official Arch Extra package, but is not installed by
this project. It was deferred because the first musical study needs an output
envelope rather than FFT data, and adding a process plus configuration file
would increase lifecycle and distribution cost. A future spectral study must
measure it against the native path before adding it. Per-application routing
continues to use `pavucontrol`, which already provides the mature PipeWire
controls without duplicating them in QML.
