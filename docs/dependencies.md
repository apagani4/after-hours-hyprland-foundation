# Runtime dependencies

## Historical Quickshell shell and recovery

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

This is the retained Quickshell/Waybar path. It remains available for recovery
and older project compositions; it is not the runtime used by the current
Noctalia private beta.

## Current Noctalia private beta

- Noctalia `5.6.0`, built from the pinned upstream revision plus the numbered
  After Hours patch series. The executable and matching resources are staged
  in a user-owned XDG data prefix; no system package is installed.
- Hyprland `0.57.x` with its matching Aquamarine/Wayland stack. The only
  complete session validation recorded so far is CachyOS x86-64 with
  Hyprland `0.57.2` and Aquamarine `0.16.0`.
- The release binary is a generic-CPU build, but still depends on the target
  system's Qt, Wayland, graphics and other shared libraries. `ldd` and the
  release preflight check the actual host libraries.
- The staging manager uses existing `git`, Bash, `flock`, `jq`, `hyprctl`,
  `Hyprland`, `gio`, `readelf` and `ldd` tools. No package manager, privileged
  installer or login service is used.
- Notifications, audio, network, display and input integrations use the
  services exposed by the current user session. Capabilities that are absent
  remain unavailable rather than being emulated.

The registered CachyOS Noctalia fallback is a separately extracted
`5.6.0-2.1` package compiled for `x86_64_v4`; it is not the portable beta
artifact and is unsuitable for CPUs that do not meet that ISA level.

## Optional utilities and fallback

- Waybar for recovery mode.
- `pavucontrol` for the external audio mixer action.
- `playerctl` is useful for external testing, but is not a runtime dependency;
  the current shell uses Noctalia's MPRIS service. The historical shell uses Quickshell's MPRIS service.
- `hyprpaper` for the optional original background helper. The helper also
  requires `jq` to order active monitors dynamically; it does not persist
  monitor names in the repository.
- `grim` and the existing screenshot/clipboard utilities supplied by the host.
- A terminal and file manager remain user choices and are not hard-coded into
  the distributable shell.

## Phase 11 everyday instruments

- `grim`, `slurp`, `wl-clipboard` and `tesseract` are optional utilities used
  by `scripts/capture.sh`. The script detects each capability and reports an
  honest fallback when it is absent; it does not upload or persist OCR source
  images.
- `cliphist` is an optional, user-enabled backend for clipboard history. It is
  available in Arch Extra and depends on `wl-clipboard`, but it is not enabled
  or installed by the project by default. The shell can still show the current
  clipboard without retaining it.
- Satty, Swappy, Hyprshot and `brightnessctl` were not installed for this
  phase. Annotation and brightness indicators therefore remain capability
  gated; no fake control is exposed.
- SwayNC remains the single notification server. The shell consumes only its
  aggregate count/DND subscription state for the bar, OSD and Everyday
  surface. A second Quickshell notification server would duplicate ownership
  of actions, history and persistence.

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
  shell runtime logic. Its logo now uses Fastfetch's OS auto-detection instead
  of assuming CachyOS; the custom color treatment remains independent of the
  detected distribution.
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

## Qt and Quickshell package alignment

The installed Quickshell package is `0.3.2` and its binary identifies a Qt
`6.12.0` build context, while the installed Qt runtime is `6.12.1`. The
configured CachyOS and Arch package candidates inspected in this phase do not
provide a synchronized rebuild. No downgrade, partial upgrade or package
replacement was performed. Before production use, the owner should either
wait for a synchronized repository update or rebuild the official package
against the complete current system using the documented procedure in
[`docs/decisions/0013-everyday-instruments.md`](decisions/0013-everyday-instruments.md).

## Phase 12 session experience

- `hyprlock` is the selected lock-screen dependency. The host has CachyOS
  `0.9.7-5.1`; its config delegates authentication to PAM and does not use a
  screenshot background.
- `hypridle` is the selected idle daemon. The host has CachyOS `0.1.8-2.1`.
  Its native D-Bus, systemd and Wayland inhibitor handling is retained.
- `uwsm` `0.27.3-1` remains the session manager. After Hours adds optional
  user units only; it does not replace the login path.
- `systemd-inhibit` and `loginctl` are provided by the systemd/logind stack and
  are used only for aggregate inhibitor state and explicit session actions.

No new package was installed in Phase 12. `cmake`, `ninja` and `cli11` were
not all present, so the proposed local Quickshell rebuild was not started.

## Phase 13 application integration

- `jq` is used by `scripts/application-profile.sh` to read the validated
  preference document; it is already used by the background helper.
- UWSM is reused for a Hyprland-only environment profile. No GTK theme daemon,
  `qt6ct`, `qt5ct`, Kvantum, icon pack, cursor pack, browser extension or
  additional framework was installed.
- Kitty's native `globinclude` and configuration watcher are used for the
  generated palette fragment.
- GTK/libadwaita, Qt/KDE, the browser and the file manager remain separate
  application boundaries. The profile intentionally does not write global
  `settings.ini` or GSettings state.

## Noctalia foundation consolidation

- The approved test runtime is the extracted official CachyOS Noctalia
  `5.6.0-2.1`; it was not installed and no package transaction was run.
- `scripts/noctalia-session.sh` uses only shell tools already required by the
  repository plus `jq`, which is already used by the background helper. It
  validates the runtime version, creates an isolated XDG tree, and does not
  enable a login unit.
- The local `ambient-instrument` contribution is a Noctalia plugin using the
  documented plugin API and native MPRIS model. It starts no media daemon and
  does not fetch remote artwork.
- During the opt-in test Noctalia owns notifications and its own bar, dock,
  wallpaper and desktop-widget surfaces. The launcher stops the previously
  detected After Hours Quickshell/Waybar, Hyprpaper and SwayNC owners and
  restores them after exit. Noctalia and SwayNC are not intentionally run
  together in this path.
- Noctalia still initializes its local community palette catalog even with
  plugin sources disabled and automatic updates disabled. No community plugin
  was cloned or executed.
- Native Noctalia Settings remains authoritative inside the isolated tree.
  The existing JSON adapter is an explicit import path only; it is not run
  concurrently with native Settings.

## Noctalia art and extensions

- The Observatory study adds no runtime package. Its three JPEG wallpapers are
  local crops of NASA's public-domain 2016 Black Marble image; provenance and
  modifications are recorded beside the assets.
- `ambient-instrument` remains an original local Noctalia plugin. It uses the
  native MPRIS model and declarative widget API; it does not add a media daemon,
  remote artwork downloader or audio analyzer.
- GraphicsMagick was used only as an already-installed offline asset export
  tool during this study. It is not a runtime dependency or an installation
  requirement.

## Product & Experience Rethink

- Noctalia, Dux/DankMaterialShell, AGS/Astal, Eww or another shell framework
  was installed. The comparison was architectural and did not justify adding
  a second resident shell.
- The running-window ribbon and field guide use the existing Quickshell,
  Hyprland and desktop-entry APIs. They add no daemon, framework, font pack,
  icon pack or GPU helper.
- `ApplicationDeck.qml` also uses the existing Quickshell `Region` mask and
  Hyprland toplevel/dispatcher APIs. It adds no minimisation service and keeps
  the old ribbon as a fallback when the shelf is disabled.
- `after-hours-action` is a fixed shell-action bridge installed by
  `scripts/install.sh --tools`. It uses `pgrep`, the Quickshell IPC client and
  existing desktop commands; it never evaluates user-provided command text.
- When the active shell is launched from the repository, the bridge selects
  that live Quickshell process by PID. For an installed shell it falls back to
  the XDG Quickshell configuration path. If neither is available, only the
  documented fixed fallback action is used.
