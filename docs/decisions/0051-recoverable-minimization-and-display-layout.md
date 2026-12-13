# ADR 0051 — Recoverable windows and explicit display arrangements

Status: Functional / Experimental; owner pointer acceptance pending.

## Context

Hyprland 0.57.2 has no general desktop minimize dispatcher. A simulated
minimize must not lose the window, change an unrelated client, or pretend to
restore tiled geometry after a monitor topology change. The existing display
surface safely previews relative positions, but the owner also needs a way to
keep a known arrangement between voluntary sessions without an automatic
writer competing with Hyprland or external configuration.

## Decision

After Hours adds the original local plugin `after-hours/window-tools`. It uses
the private special workspace `special:after-hours-minimized`, stores only
bounded origin metadata under the plugin data directory, and revalidates the
current address, PID, mapped state and workspace immediately before every
dispatch. A missing origin workspace falls back to the active workspace. The
bar widget, Guide and panel provide restoration; disappearance removes stale
metadata. It is enabled in the six existing profile overlays but remains an
experimental user-facing option. It is not a title bar and does not provide a
fake preview.

The display helper stores a confirmed snapshot after an explicit `save`
operation. Version 1 position-only records remain readable. Version 2 also
records the selected mode, available modes, scale and transform. Position
changes reuse the output-management transaction; native settings use the
session-scoped `hl.monitor` API with a fixed argv invocation, exact result
check and attempted rollback. `restore_saved` and both paths use the same
15-second independent watchdog. Unsupported modes, invalid scales,
overlapping logical rectangles and changed connectors fail closed. The
feature never applies automatically at login and does not write the main
Hyprland Lua configuration.

## Alternatives

- The community minimize plugin was inspected but is not executed or copied;
  its dependency and ownership boundary are unsuitable for an implicit beta
  dependency.
- A title bar through Hyprbars remains a separate opt-in project. No plugin or
  compositor extension is installed without explicit approval.
- A permanent display writer or automatic boot restoration would compete with
  external monitor changes and could strand a session. Explicit preview and
  confirmation are safer for this beta.

## Validation and rollback

`tests/fixtures/minimize_review.py` exercises exact minimization, panel,
restore, restore-all and stale-client removal in nested Hyprland. The existing
display UI regression and `tests/fixtures/display_persistence_review.py`
exercise preview/keep/revert, compatibility, private persistence and safe
reapplication. Disable the plugin in the isolated overlay or remove
`after-hours/window-tools` from a private profile to return to the previous
runtime behavior; restore a prior staged release through `beta-stage.py
rollback`. No official runtime or personal session is modified.
