# QtQuick visual exploration

`after-hours.qml` is an isolated, executable QtQuick prototype. It is not the
active Hyprland shell and does not replace Waybar. It exposes three visual
directions through `--variant A`, `--variant B`, and `--variant C`.

Run from a graphical Wayland session:

```sh
qmlscene6 after-hours.qml
```

The surface includes interactive workspace selection, a launcher toggle with
Space/Escape, a clock, media/audio/network/system surfaces, and one controlled
ambient animation. Press `A`, `B`, or `C` while the surface has focus to compare
the three directions without editing the file. It uses no personal paths or
host data. The QML tokens are centralized in `tokens.js` so a future
Quickshell port can reuse the same design language.

This is a QtQuick approximation because Quickshell is available in the
configured repositories but is not installed on the host. Its measurements
must not be presented as Quickshell measurements.
