# ADR 0086: Typed daily compositor preferences

- Status: implemented for the current phase; VRR editing remains blocked.
- Date: 2026-12-20
- Scope: controls owned by `compositor-preferences.py` and its Ambient Instrument panel.

## Decision

Keep shell preferences in Noctalia Settings and expose only the Hyprland options
that the After Hours helper can read, type-check, preview, and conditionally
restore. Add typed controls for mouse acceleration and scroll factor, XKB layout,
variant and options, repeat timing, Num Lock, fullscreen focus policy, and the
existing pointer/window settings. Changes to XKB, Num Lock, fullscreen focus,
extreme pointer sensitivity, or high scroll factor use a 15-second preview with
Keep and Revert actions plus an unattended rollback watchdog.

The panel inventories the effective keybinds and reports exact duplicate chord
groups without displaying command arguments. It remains read-only: editing a
bind safely would need to resolve precedence across layered config, preserve
callbacks and descriptions, and restore changes after reloads.

## VRR limit

Hyprland 0.57.2 exposes global `misc:vrr`, while monitor rules accept a `vrr`
field in `hl.monitor(...)`. Runtime status from `hyprctl monitors -j` reports
observed `vrr`/`vrr_active` state per output, but does not expose the prior
per-output rule required for a conditional rollback. `hyprctl getoption` does
not provide a monitor-specific `vrr` option. Applying a guessed mode or treating
the global `misc:vrr` value as a per-monitor rule could overwrite the owner's
policy. The panel therefore shows observed state per output and explains this
limit; it does not offer a VRR mutation control.

## Validation

- The type boundary rejects arbitrary XKB/Lua input and values outside the
  verified Hyprland ranges.
- Nested backend review covers safe Apply, stale-value rejection, XKB and
  fullscreen-focus previews, explicit Keep/Revert, the 15-second watchdog,
  external edits, persistence, reset, and session restoration.
- Nested pointer review covers the Spanish panel at 1366x768, edits and Apply,
  XKB preview and Keep, persistence after restart, and baseline restoration.
- A separate nested pointer review at 1366x768 and 1920x1080 scrolls the panel
  down and compares the panel crop before and after the wheel event. The fixture
  previously sent a negative delta from the top of the view; changing it to a
  positive delta exposed the lower keyboard controls. This was a fixture
  direction error, not a panel scrolling defect.
- Meson was not run: this phase changes no C++ or native Noctalia patch.

The settings and input controls are `Functional` in the isolated review. VRR
editing and bind editing are pending a safe, reversible API; nothing in this
phase is `Accepted` for physical daily use.
