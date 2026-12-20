# A1.3: commit dock input regions and close the launcher after dock actions

## Status

Implemented in the local Noctalia patch series as `0019-dock-input-region-commit.patch`.
Nested validation passed on the pinned Noctalia v5.6.0 build and Hyprland 0.57.2.
Physical owner validation remains pending.

## Evidence and cause

The saved `WAYLAND_DEBUG=client` trace from the failing A1.3 run showed the dock
surface `wl_surface#75` receiving `wl_surface.set_input_region(wl_region#83)`
at `19:50:12.294513`. No commit for `wl_surface#75` followed before the
pointer press at `19:50:13.413258`. The bar and dock are separate layer-shell
surfaces. `wl_surface` input-region state is double-buffered, so the dock's
new hit-test shape could remain pending while the launcher focus grab was
active. The panel surface was at `[566,216]`, size `788×650`; the old pointer
motion was outside that panel's painted/input bounds. The press arrived while
the pointer still had panel focus and cleared the focus grab.

Patch 0019 commits after `Surface::setInputRegion` applies the region. In the
final isolated trace, the dock surface region `[750,12,421×123]` is committed
before the pointer enters `wl_surface#75` at `(888,85)` and before the button
press. On the negative-origin output, `hyprctl layers -j` reported panel
`[-1354,216] 788×650`, bar `[-1914,0] 1908×68`, and dock `[-1920,945]
1920×135`. The dock region and pointer coordinates therefore agree with the
real surface geometry. This is a client-side ordering fix; no Hyprland patch
or global click shield is needed for the passing nested cases.

The same patch closes the launcher after a successful dock launch or a
single-window activation on the launcher output. Before this change, the
normal-workspace control launched Kitty but left the launcher open. It now
closes after success, while failed launches retain the open launcher for
recovery. Selecting an app intentionally changes focus and can move a
fullscreen client to another workspace; the fixture explicitly returns to
the original workspace before checking hidden-dock click-through.

## Alternatives considered

- Committing only in `Dock::updateLauncherReveal` would fix one caller but
  leave the shared `Surface::setInputRegion` contract dependent on a later
  buffer frame. The helper now commits the state it just changed.
- Disabling focus grabs or permanently promoting the shell would affect
  launcher dismissal and other outputs. The final trace showed the dock as
  the pointer target without those changes.
- A compositor-side patch would widen the maintenance surface and is not
  supported by the nested evidence. No compositor workaround was introduced.

## Validation

- `meson test` on the exact release build: 208/208 passed.
- Nested XWayland/Wayland matrix on `Review-A` at `[-1920,0]` and `Review-B`
  at `[0,0]`: floating XWayland fullscreen, tiled XWayland fullscreen, and
  native GTK fullscreen each received the first dock click, wrote the
  synthetic Kitty launch marker, closed the launcher, and restored shell
  layers to level 2. A second click with the overlay closed did not launch
  Kitty and left the fullscreen client intact.
- Normal-workspace control on both outputs: Kitty launched and the launcher
  closed. A1.1 and A1.2 passed; A1.2 clicked the real Overview bar widget and
  verified `after-hours/ambient-instrument:spatial_overview` became active.
- Workspace-switch observation: moving to workspace 2 with the launcher open
  left the panel open. The fixture records this behavior and closes it with
  Escape before cleanup.

## Rollback

Revert the local commit for this decision and remove patch 0019 from the
Noctalia series, then replay and audit the runtime from the pinned upstream
revision. Keep the earlier staged runtime and its release record intact.
