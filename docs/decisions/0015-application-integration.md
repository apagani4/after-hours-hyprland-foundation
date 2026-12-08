# ADR 0015 — Session-scoped application integration

## Status

Implemented as a reversible Phase 13 hypothesis. The visual treatment of
applications is not an owner-approved final identity.

## Context

The shell already owns its own visual tokens, while GTK, libadwaita, Qt,
Kitty, Dolphin, Firefox and SwayNC remain separate applications with their
own theming boundaries. A global GTK or Qt change would also affect the
installed GNOME and KDE sessions, which is outside the project scope.

The current host has GTK 3/4, libadwaita, Qt 6, Kitty, Dolphin, Nautilus and
Firefox. `qt6ct`, `qt5ct`, Kvantum and alternative theme installers are not
installed. Existing GTK settings and GSettings are owned by the user's other
desktop choices and are not overwritten.

## Alternatives considered

### Global GTK/GSettings or `settings.ini`

GTK's documented settings files and GSettings can control themes, icon themes,
cursors and fonts, but they are user-global. Applying them from After Hours
would couple GNOME and KDE to a Hyprland-specific profile. Rejected for the
portable installer.

### Qt platform theme packages

`qt6ct`/Kvantum could provide a configurable Qt Widgets appearance, but neither
is installed and they would add another configuration authority. They also do
not provide a universal libadwaita solution. Rejected for this phase; Qt keeps
its native platform style.

### Per-application wrappers

Wrappers can scope environment variables to one launch, but they are easy to
miss for desktop-file, D-Bus and portal launches. They remain useful for
explicit experiments, not as the primary session architecture.

### UWSM Hyprland environment profile — selected

UWSM supports compositor/session-specific environment files. After Hours now
generates `~/.config/uwsm/env-hyprland.d/after-hours-appearance`, which is
loaded only by a Hyprland/UWSM session. The generated profile contains a fixed
allow-list of appearance variables and cannot execute commands from JSON.

The `applicationTheme` preference has two validated values: `dark` emits
`GTK_THEME=Adwaita:dark`; `system` unsets that override. Cursor size remains
aligned with the compositor. GTK/libadwaita apps therefore have a coherent
dark baseline in Hyprland without changing GNOME or KDE. Qt platform style,
icon theme and browser chrome remain native until there is a tested, portable
mechanism for each boundary.

### Kitty include — selected as a complementary local integration

Kitty supports `globinclude` and live configuration reloads. The portable
Kitty profile includes one generated fragment with palette and accent tokens.
It changes only Kitty, is written atomically, and is ignored when no generated
fragment exists. A private Kitty file is only amended when it contains the
project's existing After Hours marker; unrelated files are left untouched.

## Consequences

- Application integration is real for GTK dark preference and Kitty palette.
- Qt applications such as Dolphin keep their native platform style; this is an
  explicit limitation rather than a false promise of universal theming.
- Existing global GTK settings, GSettings, browser profiles, extensions,
  cookies, history and credentials are not modified.
- Profile changes are staged through STUDIO and take effect for newly launched
  applications or the next UWSM Hyprland session. Kitty can reload its
  generated fragment through its normal configuration watcher.
- `application-profile.sh` supports `dry-run`, validation, atomic apply and a
  state backup rollback. The installer copies its helper only when the tools
  option is selected.

## Evidence and references

- [UWSM environment model](https://github.com/Vladimir-csp/uwsm/blob/master/README.md)
- [Hyprland environment guidance for UWSM](https://wiki.hypr.land/0.56.0/configuring/advanced-and-cool/environment-variables/)
- [GTK settings reference](https://wiki.archlinux.org/title/Gtk)
- [GTK 4 settings properties](https://docs.gtk.org/gtk4/property.Settings.gtk-theme-name.html)
- [libadwaita appearance boundaries](https://github.com/GNOME/libadwaita/blob/main/doc/styles-and-appearance.md)
- [Kitty configuration includes and reload](https://sw.kovidgoyal.net/kitty/conf/)
