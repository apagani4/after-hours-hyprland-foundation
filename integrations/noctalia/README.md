# Noctalia foundation adapter

This directory is an isolated, experimental integration target for After
Hours. It does not replace the Quickshell shell, install Noctalia, or change
the active session.

The adapter treats the existing After Hours JSON preferences (schema 11) as
the source of truth and renders a Noctalia `config.toml` plus a custom palette
from that state. It is intentionally one-way: Noctalia's settings UI is not a
second After Hours preference store. Until a migration is approved, the
existing STUDIO remains authoritative.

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

The adapter uses the preference file from `AFTER_HOURS_PREFERENCES`, then the
usual XDG After Hours path, and finally the distributable example preferences
when no user file exists. It never writes the preference file.

## Session safety

Do not run Noctalia beside the active SwayNC, tray host or After Hours
Quickshell instance. Noctalia claims the notification and StatusNotifier
names in a non-Plasma session. A future migration must stop the old shell,
SwayNC and conflicting tray host together, start Noctalia once, and retain
Waybar as recovery. This branch does not automate that migration.

The generated profile leaves wallpaper ownership to the existing wallpaper
path and disables Noctalia's notification daemon during the first review.
That makes the configuration safe to validate without silently claiming
session-wide services. A real Noctalia-only test must explicitly choose one
notification daemon and one tray host before launch.

## What is mapped

- bar density, position, clock, workspaces, media, network and motion;
- dock enabled/mode, open windows and ordered favourites;
- launcher icons, pinned applications and usage sorting;
- custom After Hours palette with dark/light variants;
- panel placement, shadows, borders and reduced-motion behavior;
- OSD and control-center capabilities exposed by the installed shell.

Wallpaper files, monitor names, hardware profiles and private application
paths are deliberately not copied into the generated portable profile.
Desktop widgets remain opt-in until a monitor-independent layout model is
approved.

Status: `Experimental` / `Functional adapter`, not `Polished` or `Accepted`.
