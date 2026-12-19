# 0083 — A1.3 dock click remains focused on the launcher surface

**Date:** 2026-12-19  
**Status:** Experimental; A1.3 blocked, no Noctalia patch or promotion

## Context

ADR 0082 identified a click event on a surface absent from `Dock::m_surfaceMap`
but its earlier instrumented trace did not identify that surface reliably.
This review repeats the controls and captures raw `WAYLAND_DEBUG=client` on
the exact staged Noctalia v5.6.0 runtime with patches 0001–0018. It uses
Hyprland 0.57.2, two synthetic 1920×1080 outputs (`Review-A` at `[-1920,0]`,
`Review-B` at `[0,0]`) and synthetic clients only. The nested compositor,
private D-Bus, XDG trees, Wayland sockets and input client were verified by
`scripts/nested-review.sh` before interaction.

The runtime is the existing staged candidate `798ef0488a4d` with binary
SHA-256 `0ecad89f48b78e0186c5b31c49e242b0ede2618a7b88f9c502076df938ea6853`.
No source or binary change was made during this review.

## Controls and surface geometry

- **Normal workspace:** opening the launcher and hovering/clicking Kitty in
  the dock produced `wl_pointer.enter` on dock root `wl_surface#75` at
  `(925,85)` and created the synthetic Kitty launch marker. The launcher
  remained open after the app started. Thus ordinary dock dispatch works,
  though this path does not close the launcher.
- **A1.1:** on the fixture's distinct workspace, a real bar control remained
  clickable while another workspace on that output retained a fullscreen
  client (`fullscreen:2`). Review-B's bar and dock remained at layer 2.
- **A1.2:** with the launcher over fullscreen, the actual Overview control in
  the bar selected `after-hours/ambient-instrument:spatial_overview`; this was
  an action, not merely an outside-click dismissal. The target remained at
  `fullscreen:2`.
- **Open state (`hyprctl layers -j`):** Review-A listed level 3 entries in
  this order: `noctalia-panel` at `[-1354,216]`, `788×650`; the bar at
  `[-1914,0]`, `1908×68`; the dock at `[-1920,945]`, `1920×135`. Review-B's
  bar `[6,0]`, `1908×68`, and dock `[0,945]`, `1920×135`, stayed at level 2.
  The saved full JSON is in the evidence directory.
- **Protocol setup:** the panel is root `wl_surface#117`,
  `zwlr_layer_surface_v1#103`, namespace `noctalia-panel`, attached to
  `wl_output#35`. Noctalia sets anchor mask `5`, size `788×650`, exclusive
  zone `-1`, margins `(top=216,right=0,bottom=0,left=566)`, initially
  keyboard interactivity `1`, then `2`; buffer scale is `1` and
  `wp_viewport` destination is `788×650`. It replaces the default input region
  with `(14,14,760×620)` and commits it. Dock root `wl_surface#75` is
  layer-surface proxy `#78`, namespace `noctalia-dock`; its promoted input
  region in the test includes `(750,12,421×123)`. The visible Kitty target at
  output-local `(888,1030)` is inside that dock region.
- The active focus grab `#113` contains panel root `#117`, bar roots `#65` and
  `#70`, and dock roots `#75` and `#79`. The earlier grab `#64` is replaced.
  The dock root is not recreated when promoted: `LayerSurface::setLayer()` in
  pinned Noctalia sends `zwlr_layer_surface_v1.set_layer` and commits the same
  surface. `Dock::m_surfaceMap` retains the same `wlSurface()` pointer.

## Exact A1.3 trace and routing result

The exact-point run moves the verified nested pointer to Review-A output-local
`(888,1030)`, visibly over Kitty. Given the open-state layer geometry, that
point is `(322,814)` relative to the panel rectangle. The client trace then
shows:

```text
[19:50:12.294413] -> zwlr_layer_shell_v1#24.get_layer_surface(new id zwlr_layer_surface_v1#103, wl_surface#117, wl_output#35, 3, "noctalia-panel")
[19:50:12.294418] -> zwlr_layer_surface_v1#103.set_anchor(5)
[19:50:12.294420] -> zwlr_layer_surface_v1#103.set_size(788, 650)
[19:50:12.294424] -> zwlr_layer_surface_v1#103.set_margin(216, 0, 0, 566)
[19:50:12.294427] -> zwlr_layer_surface_v1#103.set_keyboard_interactivity(1)
[19:50:12.294440] -> wl_region#112.add(14, 14, 760, 620)
[19:50:12.294442] -> wl_surface#117.set_input_region(wl_region#112)
[19:50:12.294448] -> hyprland_focus_grab_manager_v1#23.create_grab(new id hyprland_focus_grab_v1#64)
[19:50:12.294451] -> hyprland_focus_grab_v1#64.add_surface(wl_surface#117)
[19:50:12.294459] -> hyprland_focus_grab_v1#64.add_surface(wl_surface#75)
[19:50:12.294463] -> hyprland_focus_grab_v1#64.commit()
[19:50:12.294502] -> zwlr_layer_surface_v1#78.set_layer(3)
[19:50:12.294505] -> wl_surface#75.commit()
[19:50:12.294511] -> wl_region#83.add(750, 12, 421, 123)
[19:50:12.294513] -> wl_surface#75.set_input_region(wl_region#83)
[19:50:12.294697] -> wp_viewport#53.set_destination(788, 650)
[19:50:12.295122] wl_pointer#3.enter(74, wl_surface#117, -0.00781250, -0.00781250)
[19:50:12.394769] -> hyprland_focus_grab_manager_v1#23.create_grab(new id hyprland_focus_grab_v1#113)
[19:50:12.394777] -> zwlr_layer_surface_v1#103.set_keyboard_interactivity(2)
[19:50:12.394779] -> wl_surface#117.commit()
[19:50:12.394787] -> hyprland_focus_grab_v1#113.add_surface(wl_surface#75)
[19:50:12.394790] -> hyprland_focus_grab_v1#113.commit()
[19:50:13.020180] wl_pointer#3.motion(42506272, -466.00000000, 284.00000000)
[19:50:13.413258] wl_pointer#3.button(75, 42506666, 272, 1)
[19:50:13.413280] wl_pointer#3.button(80, 42506665, 272, 0)
[19:50:13.413283] wl_pointer#3.leave(81, wl_surface#117)
[19:50:13.413310] hyprland_focus_grab_v1#113.cleared()
```

The `wl_pointer.button` protocol event carries serial, time, button and state;
it does **not** carry a surface or coordinates. Its current pointer focus is
established by `enter` and remains `wl_surface#117` until the `leave`. There
is no `leave(#117)` / `enter(#75)` before the press. The visible pointer is
over the Kitty icon, and the dock root is explicitly whitelisted, yet the
client receives the press while focused on the panel root. At this exact point
the last client-reported motion is `(-466,284)`, not the `(322,814)` derived
from the layer geometry. That discrepancy is preserved as evidence; the
server-side coordinate transform was not instrumented. Both coordinates are
outside the panel's configured input region: `(322,814)` is below its `y=634`
limit, while `(-466,284)` is outside its horizontal `x=14…774` range.

The first click produces no Kitty marker and no underlay marker, closes the
panel, clears the focus grab, and leaves the fullscreen client at `2`. After
the panel is closed and the pointer is moved back, a second click reaches the
synthetic underlay; it does not launch Kitty. The closed-state bar and dock
remain at level 2 and are click-through.

This distinguishes the two proposed causes: Hyprland's Wayland pointer focus
is on the panel surface at the protocol boundary. Noctalia does not receive a
Wayland event on dock proxy `#75` and then redirect it to the panel. Its input
dispatcher offers the same surface-tagged pointer event to bar, dock and
panel handlers; `Dock::onPointerEvent()` looks up `event.surface` in
`m_surfaceMap` and does not find panel root `#117`. `PanelManager` then closes
on `hyprland_focus_grab_v1.cleared`. This is a Hyprland focus-grab/hit-test
interaction. The client trace cannot expose Hyprland's intermediate
`foundSurface`, so it does not prove which internal hit-test candidate was
rejected or establish a standalone compositor defect.

Pinned Noctalia source confirmation: `src/app/application_ui.cpp` dispatches
the unchanged event through the bar, dock and panel handlers;
`src/shell/dock/dock.cpp` performs the `m_surfaceMap` lookup at the dock
handler; `src/shell/panel/panel_manager.cpp` installs the clear callback; and
`src/shell/wayland/layer_surface.cpp` implements the layer update in place.

The pinned compositor code is in
[`InputManager.cpp` for v0.57.2](https://github.com/hyprwm/Hyprland/blob/v0.57.2/src/managers/input/InputManager.cpp),
[`FocusGrab.cpp`](https://github.com/hyprwm/Hyprland/blob/v0.57.2/src/protocols/FocusGrab.cpp)
and [`LayerSurface.cpp`](https://github.com/hyprwm/Hyprland/blob/v0.57.2/src/desktop/view/LayerSurface.cpp).
The client route is consistent with the focus-grab lifecycle and the observed
cleared callback, but server-side tracing would be needed to attribute the
precise failed hit-test decision.

## Regression results

| Case | First click with launcher open | State after close | Status |
|---|---|---|---|
| Normal workspace dock Kitty | Kitty marker created; actual Kitty client appeared | Launcher stayed open | Functional control; dismissal remains separate |
| XWayland `floating=true`, `fullscreen=2` | Kitty marker absent; underlay marker absent | Panel closed; fullscreen kept `2`; second click reaches underlay | A1.3 blocked |
| XWayland `floating=false`, `fullscreen=2` | Kitty marker absent; underlay marker absent | Panel closed; fullscreen kept `2`; second click reaches underlay | A1.3 blocked |
| Native GTK Wayland `fullscreen=2` | Kitty marker absent; underlay marker absent | Panel closed; fullscreen kept `2`; second click reaches underlay | A1.3 blocked |

Escape and click outside the bar/dock close the panel. A focus dispatch to a
window on Review-B changes focus but leaves the launcher open. The attempted
workspace check did not actually change Review-A's workspace (`2` remained
`2`, focus was on Review-B), so that result is inconclusive.

## Decision and alternatives

Do not add patch 0019 or alter the staged binary. Reordering the dock in the
focus-grab list is ineffective because both dock roots were already present;
recreating the root would discard neither the demonstrated surface identity
nor the compositor routing. A global click shield, permanently raising the
shell, synthetic click forwarding or persistent `dock-show` would change
dismissal or input semantics and mask the routing error. No narrow client-only
mitigation has been proven that preserves fullscreen, per-output isolation,
outside dismissal and dock click semantics. Keep A1.3 blocked until a
Hyprland-side trace or a supported compositor fix explains and corrects this
surface selection.

Candidate `798ef0488a4d-0ecad89f48b7` remains staged and stopped. Shared
`Current`/`Previous` remain unchanged. Do not promote this candidate for
daily-use testing based on the failed A1.3 path.

## Evidence and rollback

Full-resolution synthetic captures, the saved `hyprctl layers -j`, exact
filtered Wayland trace, control JSON and three-variant matrix are stored in
`$XDG_STATE_HOME/after-hours/previews/a1-3-click-routing-798ef04/`; all files
are covered by the verified `SHA256SUMS`. The exact `(322,814)` geometry
capture and raw trace are in `exact-point-322/`.

No runtime, patch or configuration file was changed. The only tracked change
is this decision record and the correction note in ADR 0082. Revert that
documentation-only change if the evidence is superseded; retain the staged
candidate and prior release pointers.
