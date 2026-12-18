# ADR 0079 — Keep fullscreen clients click-through after voluntary shell reveal

Status: Experimental; isolated Wayland/XWayland validation pending final staged replay and physical owner review.

## Context

The 0016 launcher flow restored the bar and dock to their configured Top layer
when its panel closed, but it restored only layer and visibility state. A
synthetic XWayland fullscreen client on an output at a negative origin then
painted behind those layer surfaces while a click in the top 54 logical pixels
failed to reach the client. The pointer control clicked the same client before
fullscreen successfully. This matched the owner's report of an invisible,
interactive bar in a game; layer-level inspection alone did not reveal the
input-region fault.

## Decision

Treat true fullscreen as an input-lifetime condition in addition to the
launcher layer-promotion condition. While true fullscreen is active on an
output and the native launcher is not open on that output, set the After Hours
bar and dock input regions on that output to empty. Recalculate on foreign
toplevel, workspace, and output changes. When the owner opens the launcher,
normal input regions return on only the attached output; the existing 0016
Overlay promotion remains scoped to that output. Closing the launcher restores
click-through while fullscreen remains active. Exiting fullscreen restores
the configured input regions.

The rule does not alter fullscreen, focus, reserved space, or the configured
layer. Other outputs are evaluated independently. Existing dock/bar
auto-hide reveal strips remain usable outside true fullscreen.

## Alternatives considered

- Keep only the 0016 layer restoration: rejected; the panel closed but the
  fullscreen app still lost pointer input.
- Promote every surface to Overlay: rejected; it changes visual stacking but
  does not prevent an invisible layer surface from intercepting clicks and
  would expand scope across outputs.
- Disable all bar/dock pointer input permanently: rejected; it removes normal
  everyday controls and edge reveal outside fullscreen.
- Minimize or unset fullscreen when revealing the shell: rejected; the owner
  asked to keep true fullscreen and focus stable.

## Validation and rollback

Reproduce on `scripts/nested-review.sh --xwayland` with XWayland client A
floating and in true fullscreen on a negative-origin output, plus a tiled
client B on the same workspace. Validate top-edge input before opening,
visible launcher input while promoted, and game input after each close path.
Run the same sequence with Wayland fullscreen clients, one/two outputs, and
the Gaming standalone-Super opt-out. Rebuild and replay the Noctalia v5.6.0
patch series from upstream `a5444b9` before staging.

Rollback by removing patch `0017-fullscreen-click-through-input.patch` from
the series and restoring the previously staged 0016 runtime. Keep the 0016
source manifest and executable unchanged.
