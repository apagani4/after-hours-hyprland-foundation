# Phase 03 composition studies

These are executable Quickshell studies, not static mockups. They share the
same live Hyprland, MPRIS, PipeWire, networking and desktop-entry bindings and
are launched one at a time:

```sh
qs -n -d -p components/quickshell/study-rail.qml
qs -n -d -p components/quickshell/study-ledger.qml
qs -n -d -p components/quickshell/study-corner.qml
```

The selected composition is copied into `components/quickshell/` as the
`ledger` study. `scripts/shell-mode.sh` remains the supported switch for the
selected shell and Waybar fallback.
