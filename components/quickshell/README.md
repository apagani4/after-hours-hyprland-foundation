# Native Quickshell shell

This is the first functional After Hours shell for Quickshell `0.3.2`. It is
kept isolated from the active Hyprland configuration until explicitly enabled.

Run it from the repository root in an existing Wayland session:

```bash
qs -p components/quickshell
```

The shell creates one layer-shell bar per detected monitor and binds to
Quickshell's native Hyprland, MPRIS, PipeWire, NetworkManager and desktop-entry
models. Notifications continue to be handled by the existing `swaync` daemon.

The host uses Hyprland's Lua configuration, so workspace clicks dispatch
`hl.dsp.focus({ workspace = N })`, not the legacy textual dispatcher form.

The selected `ledger` composition is an exploratory combination of editorial
rhythm, cinematic depth and underground restraint. Tokens live in `Theme.qml`;
no personal path, host identifier or simulated service value is embedded.

For live comparison, run `qs -p components/quickshell/study-rail.qml`,
`study-ledger.qml` or `study-corner.qml`. Only the ledger is the selected
implementation exposed by `shell.qml`; the other two remain reversible studies.
