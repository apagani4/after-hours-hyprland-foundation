# Optional user-session units

These units are templates for an explicit After Hours activation. They are
not enabled by the installer and must not be copied into GNOME or Plasma
autostart paths.

They are designed for a Hyprland session already managed by UWSM:

```sh
systemctl --user daemon-reload
systemctl --user enable --now after-hours-hypridle.service
systemctl --user enable --now after-hours-quickshell.service
```

Before enabling the shell unit, stop the fallback with
`scripts/shell-mode.sh waybar` or `scripts/shell-mode.sh stop`; never run both
shells at the same time. To revert, use:

```sh
systemctl --user disable --now after-hours-quickshell.service after-hours-hypridle.service
```

`after-hours-quickshell.service` starts the wallpaper helper before the shell,
so an enabled user unit does not recreate the black-background startup state
seen when Hyprland has `force_default_wallpaper=0`. The helper remains scoped
to the After Hours session and uses the existing optional hyprpaper process.

`after-hours-hypridle.service` renders the validated local preference values
into `~/.config/hypr/hypridle.conf` before starting. The render helper backs
up an existing file under the XDG state directory. UWSM remains responsible
for the compositor and graphical-session lifetime; these units only attach to
`graphical-session.target`.

The unit files use `%h`, XDG paths and generic package names. They do not
contain a user's home path, monitor name, or credential.
