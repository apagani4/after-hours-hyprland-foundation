# Noctalia foundation adapter

This directory is an isolated, experimental integration target for After
Hours. It does not replace the Quickshell shell, install Noctalia, or change
the active session.

The adapter treats the existing After Hours JSON preferences (schema 11) as
an import source and renders a Noctalia `config.toml` plus a custom palette
from that state. It is intentionally one-way. The portable project still
uses STUDIO as its authority, while the isolated foundation session below
uses Noctalia's native Settings as its sole live authority. The two writers
must not be run against the same XDG tree.

The graphical study uses `profiles/after-hours-study.toml` as a native
Noctalia overlay. Inside the disposable preview, that TOML plus Noctalia's
own `settings.toml` are the authority; the adapter is not re-run while
exploring the native Settings or widget editor. This prevents two writers from
silently undoing each other.

The current creative study extends this rule. `after-hours-atelier.toml`,
`after-hours-tidal.toml`, `after-hours-paper.toml` and
`after-hours-observatory.toml` are four real,
structurally different Noctalia compositions. They use original procedural SVG
wallpapers, a public-domain photographic crop and palettes stored in the
repository, but keep the native Noctalia Settings and widget editor
authoritative inside the temporary XDG tree. The JSON adapter is intentionally
skipped for creative profiles, so an older bar cannot be merged back into the
selected composition.

## Persistent isolated foundation session

For a repeatable, reversible live test, use `scripts/noctalia-session.sh`.
It accepts the already inspected Noctalia 5.6.x runtime, creates a persistent
but isolated profile under the user's XDG state directory, and never enables
Noctalia at login:

```sh
./scripts/noctalia-session.sh runtime /path/to/noctalia
./scripts/noctalia-session.sh runtime-experimental /path/to/patched/noctalia
./scripts/noctalia-session.sh private-alpha --theme observatory

# Optional flagship window treatment; restored exactly on Ctrl-C/restore.
./scripts/noctalia-session.sh start --theme observatory --window-treatment
```

`runtime` validates 5.6.x and the adjacent Noctalia resource tree once, then
remembers only that executable path in the private state directory. The
separate `runtime-experimental` registration is used by `private-alpha` and
never replaces the official runtime record. It also resolves the isolated
source assets required by a user-built patched binary. Neither command copies,
installs or downloads a runtime. If the approved runtime or its resources are
removed, the next start fails safely until a new explicit path is registered.

For the live validation on CachyOS, the approved source was the official
Noctalia `5.6.0-2.1` `x86_64_v4` package. Its published SHA-256 was checked
against the downloaded archive and its CachyOS signature was verified before
extracting it as an unprivileged user. The extracted tree must retain both
`usr/bin/noctalia` and `usr/share/noctalia`; the package is not committed to
this repository. The exact recovery record is in
`docs/decisions/0031-noctalia-runtime-live-validation.md`.

The command runs in the foreground. Ctrl-C stops only the recorded Noctalia
process, closes the temporary ownership window and restores the After Hours
shell/services detected before launch. The explicit recovery form is:

```sh
./scripts/noctalia-session.sh restore
```

The `private-alpha` entry point is the short daily-use path. It selects the
registered `0001+0002` runtime, Observatory, the reversible window treatment
and the `everyday` behaviour preset. Presets are session behaviour, not a
second preference system:

```sh
./scripts/noctalia-session.sh private-alpha --mode everyday
./scripts/noctalia-session.sh private-alpha --mode ambient
./scripts/noctalia-session.sh private-alpha --mode gaming
```

`everyday` reserves the dock's real exclusive zone so tiled windows are not
covered, keeps the desktop clock visible and routes media to the attached
Media Ribbon. `ambient` is intended for an idle desktop. `gaming` disables
desktop widgets and enables Noctalia's native smart auto-hide on each
bar/dock surface; it is not a gaming benchmark or a claim about a real game.
Native Settings remains authoritative for layout and personal choices outside
these explicit session-behaviour overrides.

The everyday policy is passed to the original plugin only for the lifetime of
the experimental process. It prevents the desktop scene from repeating the
same MPRIS track that is already owned by Media Ribbon; it does not rewrite
the user's widget settings. The first alpha start also seeds the dock once
from installed desktop entries (terminal, file manager and browser), omitting
roles that are unavailable on the host. Native Settings can replace those
favorites afterwards.

With runtime patch 0003, clicking an icon with multiple windows opens its
window picker. Click a title to focus that window and its workspace, or the
indented Close action to close only that window. Right-click still opens
application actions and favorites. A fresh calendar seed uses the full
seven-column width. If a previously saved Observatory calendar clips,
resize it to 384 logical pixels in the native widget editor.

Useful operations are `status`, `backup`, `export --output FILE`, and
`theme atelier|tidal|paper|observatory`. Theme switching backs up the isolated tree and
replaces only the seed profile; native `settings.toml`, widget placement and
other Settings changes remain separate. The session generates its small
runtime overlay outside the repository, places the original local ambient
widget per detected output, applies the selected original wallpaper pair and
enables the local theme picker bar control. The picker separates the active
palette, wallpaper and bounded bar/dock arrangement; it does not replace
favorites, widgets or module membership. Open it from the bar or with:

```sh
noctalia msg panel-toggle after-hours/ambient-instrument:theme_picker_panel
```

During this session Noctalia owns its notification daemon and its shell
surfaces. The historical Quickshell, Hyprpaper, SwayNC and Waybar processes
are restored according to the ownership recorded before launch. This is a
temporary ownership policy, not a login migration. The local
`after-hours/ambient-instrument` plugin is original After Hours code; it is
loaded only by this opt-in session and reads the native MPRIS model without a
second media daemon. Studio in plugin version 0.6.0 has separate Colors,
Wallpaper, Bar and dock, and Review views. Apply changes commits only the staged
categories. Discard clears the draft. The panel reverses successful writes
after a failed sequence and offers Undo last while the applied values still
match. The header now states the applied composition separately from the
pending draft, so a selected option is not presented as already saved.
Arrangement preserves widget placement, favorites, module membership,
plugin settings and behavior. Its compact and expanded media layouts
remain distinct, use a documented update interval and hide idle media by
default. The theme picker is now a focused composition surface, not a second
Settings application. The contract is documented in `compositions/README.md`
and ADRs 0042 and 0043.

The local bar entry must remain fully qualified as
`after-hours/ambient-instrument:theme_picker` in native profiles. The plugin
uses API 55 for its progress ring; the registered CachyOS 5.6 runtime is the
validated target for this experimental branch. Open Studio via the labeled bar
button or the native IPC form shown above. Review shows the selected wallpaper
sample and, for supported presets, a layout diagram. Actual windows and
per-output overrides are outside that diagram.

Every creative profile also exposes a labeled `Guide` bar entry. It opens the
After Hours field guide, a small route map for real everyday actions: launcher,
terminal, files, browser, workspaces, close-window, audio, notifications,
clipboard, Settings and STUDIO. The guide uses fixed reviewed argument lists
and Noctalia's own panels; it is not a second command runner or preference
store. Profiles seed native Control Center shortcuts for Wi-Fi, Bluetooth,
notifications, audio, media and one After Hours `Tools` shortcut. That shortcut
opens a small route list for the native widget editor, reusable widget
compositions, Displays, this session's compositor preferences, STUDIO, Guide
and full Noctalia Settings. The native Control Center remains responsible for
network, audio, notification and media controls; the Tools panel is a route
into existing surfaces, not another settings store. The guide reports the
current compositor, bar, dock, theme mode and clipboard availability, and keeps
the keyboard route visible.

`Widget compositions` is distinct from STUDIO's palette, wallpaper and
bar/dock appearance choices. It applies four reusable widget arrangements or
user-saved layouts through Noctalia's native `config-set` boundary. It only
changes `enabled`, `cx`, `cy` and placement dimensions for the clock, calendar,
Ambient Instrument and System Atlas entries it recognizes. It does not add
widgets or change their order, per-widget settings, favorites, bar modules or
behavior preferences; use Noctalia's widget editor to add and place widgets.
Draft selection is separate from Apply. The transaction record allows Undo and
recovers an interrupted write only where current values still match the
After Hours target, preserving later external edits. User layouts are stored
in the plugin's private data directory as bounded, versioned JSON; import is
explicitly from clipboard and rejects unknown widget types and malformed data.
Output positions are normalized against sorted output roles, not saved
connector names, so a saved layout can adapt to a different display set.

The `Windows and input` panel also exposes pointer acceleration profile,
keyboard repeat rate and delay. These use the same allowlisted, session-scoped
compositor preference helper as pointer focus, spacing and window effects.
Reset returns to the session baseline. No option is written to the user's main
Hyprland configuration.

Application integration remains deliberately scoped: the session helper can
generate a temporary GTK/Kitty appearance profile, while Qt applications and
Firefox retain their own native or profile-scoped appearance. The guide does
not claim universal theming and does not modify global GNOME, KDE, GSettings or
private browser profiles.

The current Observatory overlay is the provisional flagship composition. It
keeps a small scene group (launcher and real workspaces), a centered clock and
contextual system/media groups instead of duplicating a global active-window
title on every output. The generated overlay places one readable calendar on
the last detected output and gives the original ambient widget a compact
horizontal or expanded editorial layout depending on its native widget
setting. These are native desktop widgets, not a second dashboard layer.

In the experimental patched runtime, Observatory gives the media group its own
primary action. It opens the original `media_ribbon` panel from
`after-hours/ambient-instrument` using Noctalia's attached-panel lifecycle. The
bar group and panel therefore share an anchor and reveal policy; the panel
contains real MPRIS metadata and transport actions rather than a simulated
control surface. This journey requires patch 0002 and is classified
Functional / Experimental until pointer and keyboard acceptance is performed.
The everyday/ambient session policy keeps the desktop scene's media rendering
disabled so the same track is not shown twice; the attached ribbon remains the
single media surface. The desktop scene itself stays useful as an ambient
clock. This is a reversible session policy, while the placement and personal
widget settings remain in native Settings.

Its content-sized dock uses the `top` layer, which keeps it available during
normal tiled work while allowing a real fullscreen client to cover it on its
own output; the other monitor keeps its own bar and dock. The optional
`--window-treatment` switch applies a temporary solid active border, softer
rounding and restrained shadow, records the exact current Hyprland values, and
restores them on exit or `restore`. The composition is Functional /
Experimental, not Polished or Accepted.

The runtime-development branch also contains an opt-in native patch for a
group-level contextual panel action. With patch 0002 applied after patch 0001,
an Observatory capsule group may declare:

```toml
panel = "control-center"
panel_context = "home"
```

The primary click of each group member then uses the existing anchored panel
route. This is an experimental source capability, not supported by the
official CachyOS binary or by Noctalia Settings 5.6. The official runtime and
the unpatched shell remain the recovery path.

## Why this base

Noctalia is a native Wayland/OpenGL ES shell rather than a QtQuick shell. Its
current architecture has separate services, bars, dock, panels, desktop
widgets, launcher, notifications, OSD, settings and a plugin boundary. This
gives After Hours a mature desktop surface to shape while avoiding the
Quickshell/Qt build-runtime warning.

The choice is provisional and reversible. This branch contains only an
adapter and configuration; it is not an approval to promote Noctalia to the
login session.

## Generate and validate

With a Noctalia binary available:

```sh
./scripts/noctalia-adapter.sh --validate
```

To inspect the generated configuration without writing a file:

```sh
./scripts/noctalia-adapter.sh --print
```

To write a disposable configuration directory, use an explicit temporary
path outside the repository:

```sh
tmp_dir=$(mktemp -d)
./scripts/noctalia-adapter.sh --output "$tmp_dir/config.toml"
NOCTALIA_CONFIG_HOME="$tmp_dir" noctalia config validate "$tmp_dir"
```

For the complete isolated graphical study, with an approved binary already
available:

```sh
NOCTALIA_BIN=/path/to/noctalia ./scripts/noctalia-preview.sh --start
```

To run one of the isolated creative compositions:

```sh
NOCTALIA_BIN=/path/to/noctalia ./scripts/noctalia-preview.sh \
  --creative-set paper --start
```

Valid sets are `atelier`, `tidal`, `paper` and `observatory`. The command copies the
repository palettes into a temporary profile, disables official and community
plugin sources, applies the matching original wallpaper pair per detected
output, and leaves no persistent Noctalia configuration behind. Stop it with
Ctrl-C and restore the usual shell with the recovery command below.

The command refuses to start beside the repository's Quickshell instance,
keeps the profile under `/tmp`, and stops only the temporary Noctalia process
when interrupted. It does not stop or alter SwayNC, Hyprpaper, Hyprland or any
login unit. Restore the normal shell with the existing recovery procedure
afterwards.

The adapter uses the preference file from `AFTER_HOURS_PREFERENCES`, then the
usual XDG After Hours path, and finally the distributable example preferences
when no user file exists. It never writes the preference file.

## Session safety

Do not run Noctalia beside the active SwayNC, tray host or After Hours
Quickshell instance. Noctalia claims the notification and StatusNotifier
names in a non-Plasma session. A future migration must stop the old shell,
SwayNC and conflicting tray host together, start Noctalia once, and retain
Waybar as recovery. This branch does not automate that migration.

The older preview command leaves wallpaper ownership to the existing path and
disables Noctalia's notification daemon. The foundation session is different:
it explicitly stops the previously detected After Hours owners and lets
Noctalia own its notification service for the duration of the test. This
separation prevents an apparently working but duplicated session stack.

Noctalia 5.6 still initializes its local community-palette catalog even when
plugin sources are disabled and automatic plugin updates are set to `none`.
The creative preview found no cloned plugin source and executes no community
plugin, but the catalog behavior remains an upstream runtime detail to review
before distribution.

## What is mapped

- bar density, position, clock, workspaces, media, network and motion;
- dock enabled/mode, open windows and ordered favourites;
- launcher icons, pinned applications and usage sorting;
- custom After Hours palette with dark/light variants;
- an experimental native composition with accordion bar groups, a content-sized
  dock, real control-center shortcuts, and optional clock/calendar desktop
  widgets;
- panel placement, shadows, borders and reduced-motion behavior;
- OSD and control-center capabilities exposed by the installed shell.

Wallpaper files, monitor names, hardware profiles and private application
paths are deliberately not copied into the generated portable profile.
The study profile enables desktop widgets only inside its isolated preview;
the normal adapter keeps them opt-in until a monitor-independent layout model
is approved.

Status: foundation launcher and local plugin are `Functional` / `Experimental`;
the visual compositions remain `Experimental` and are not `Polished` or
`Accepted`.

The creative compositions are `Experimental` / `Functional` for review. Paper
is the provisional visual lead because its light material, recognizable
application icons, restrained top bar and content-sized dock formed the
strongest complete desktop composition in the same live session. This is not
owner approval and does not change the default shell.

### Viaduct

`bash scripts/noctalia-session.sh theme viaduct` selects the optional seed and
makes a backup. Then use `bash scripts/noctalia-session.sh private-alpha
--theme viaduct --mode everyday`. Omit `--theme` on subsequent launches to keep
wallpaper choices. `bash scripts/noctalia-session.sh restore` returns to the
historical session. Settings takes precedence for saved customizations.
STUDIO applies palette and wallpaper only. A complete seed switch is a
separate operation. Fresh Viaduct layouts seed a calendar on one output.
Existing widget layouts remain owned by Settings.

The experimental runtime hides widgets on the occupied output in everyday and
during fullscreen in ambient. The native editor remains accessible. The dock
uses the existing exclusive zone in everyday. An optional per-process Kitty
palette is available with
`kitty --config integrations/noctalia/apps/viaduct-kitty.conf`.
