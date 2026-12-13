# ADR 0052 — Native display previews and reload-safe Super

Status: Functional / Experimental; owner physical acceptance pending.

## Context

The private beta already had a safe position-only output transaction. The
owner also needs a comprehensible way to change supported mode, fractional
scale and orientation, and a voluntary Super launcher must survive a
compositor configuration reload without installing duplicate binds. The
personal compositor cannot be used for either validation path.

## Decision

The display helper stores version-2 snapshots with the current mode,
available modes, scale and transform. Position-only previews continue to use
`zwlr_output_manager_v1`; native settings previews call the isolated session's
existing `hl.monitor` API through a fixed argv `hyprctl eval` invocation. The
helper validates output identity, mode capability, numeric bounds, logical
overlap and the exact resulting monitor snapshot. The 15-second watchdog and
Keep/Revert journal are shared by both methods. On a partial native failure it
tries to reapply the verified `before` snapshot and reports failure if that
rollback does not complete. Version-1 position-only saves remain readable.

The Displays panel keeps position and native settings as separate actions.
The native action is a preview, not a silent write. Saved native settings are
reapplied only after an explicit user request. Workspace assignment and
physical output topology remain outside this transaction until Hyprland offers
a safe, testable semantic for them.

The original Super implementation remains opt-in. The window-tools plugin
listens to Noctalia's `configreloaded` event and, only when the session was
explicitly started with Super enabled and is not gaming, checks actual binds
before reapplying the verified Lua source. It preserves a pre-existing
standalone Super bind and never starts a polling watcher.

## Alternatives

- Editing the main Hyprland Lua configuration was rejected: it would create a
  second writer and violate the session-scoped, reversible boundary.
- Applying all monitor fields through the Wayland output-management protocol
  was rejected: the available protocol subset and Hyprland 0.57.2 do not
  expose the native mode/scale/transform transaction used by this Lua setup.
- A persistent watcher for Super was rejected: it would create an unsolicited
  writer and could reintroduce a launcher after the user deliberately removed
  it. The compositor reload event is sufficient.
- Hyprbars remains uninstalled and permission-gated; this ADR does not fake
  title-bar controls.

## Validation and rollback

`tests/fixtures/display_settings_review.py` validates version-2 persistence,
fractional scale, transform, supported-mode validation, confirmation, saved
reapplication and fail-closed invalid input in nested Hyprland. The existing
display controls and persistence fixtures still pass. The isolated
`super_reload_review.py` validates reactivation after reload, duplicate guard,
focus and Escape; the everyday controls fixture remains separate so its
workspace/output geometry is not invalidated by an intentional reload.

Use **Restaurar** or **Deshacer disposición** for a pending or kept display
change. Removing the `after-hours/window-tools` plugin or using the previous
staged release removes the Super reactivation and native display UI without
touching the official runtime or personal session.
