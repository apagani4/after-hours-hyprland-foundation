# 0082 — Fullscreen dock click is routed to the launcher surface

**Date:** 2026-12-19
**Status:** Experimental; A1.3 remains blocked and the candidate must not be promoted

> **Correction:** the raw client-side Wayland capture and exact coordinate run
> in [ADR 0083](0083-a13-wayland-route-confirmation.md) supersede the route
> details below. In particular, the first click does clear the active focus
> grab, and the panel root receives the pointer focus; the prior wording about
> the first click and subsequent dock enter mixed separate observations.

## Context

ADR 0081 recorded a failed dock click as a pointer event on a surface absent
from `Dock::m_surfaceMap`. A follow-up needed to identify the actual Wayland
surface and compare the launcher ordering patch 0019 with the preceding 0018
runtime before preserving that experiment.

## Evidence

The probe ran through `scripts/nested-review.sh --xwayland` on Hyprland 0.57.2
with synthetic 1920×1080 outputs at `Review-A=[-1920,0]` and `Review-B=[0,0]`,
and a floating XWayland client at `fullscreen: 2` on Review-B. Its diagnostic
Noctalia build was external to the checkout and contained temporary logs in
Dock, PanelManager, WaylandSeat and `Surface::setInputRegion`; it was not
packaged or staged.

- Dock roots were created once per output: `layer:noctalia-dock` (`proxy=75`,
  output 72) and (`proxy=79`, output 73). Both remain the two entries in
  `Dock::m_surfaceMap`. No second creation occurred during launcher reveal or
  pointer movement. `LayerSurface::setLayer` calls
  `zwlr_layer_surface_v1_set_layer` on the existing layer surface; it does not
  create a new `wl_surface`.
- The focus-grab whitelist contained the launcher panel root, both bar roots,
  and both dock roots, including the exact dock `proxy=79` pointer present in
  `m_surfaceMap`.
- The first dock-zone button event was delivered to the active panel root
  (`namespace=noctalia-panel`, `proxy=114`), not to a dock child or dock root.
  That root is created by `PanelManager` as a layer surface using the configured
  floating layer, whose default is `overlay` (layer 3). The logged input region
  was `(14,14,760×620)` in a configured `788×650` buffer. At click time the
  panel root still received local coordinates `(322,814)`, outside that region;
  `Dock::onPointerEvent` saw a non-mapped panel surface and no dock button
  callback followed. There was no `A1GRAB_CLEARED` event at that point.
- After the first click closed the launcher, the next pointer enter reached
  dock root `proxy=79` and `m_surfaceMap` contained it. The dock and bar had
  returned below Overlay. No button event reached the dock before the closed-
  state click timed out; this is consistent with the auto-hidden, click-through
  fullscreen state, not a stale dock map entry.
- The fixture's former “hover changed” pixel assertion was not proof of
  `wl_pointer.enter`: the launcher reveal animation also changes dock pixels.
  The updated fixture reports it only as a pixel change and uses the client
  Wayland trace as the pointer-enter authority.
- The same A1.3 failure occurred with the 0018 build and with 0019. A1.1 and
  A1.2 passed on both. Thus 0019 does not fix the failing path.

## Decision

Remove `0019-prepare-launcher-surfaces-before-focus-grab.patch` from the replay
series. Its reordering did not change A1.3, the dock roots were already in the
focus-grab whitelist, and keeping an unproven ordering experiment would obscure
the actual input-routing failure. Preserve the A1.3 regression fixture and
the prior staged release unchanged.

Do not add a generic click shield, raise the whole shell, or synthesize a dock
click from panel coordinates. Those approaches either change outside-click
semantics or invent a second app-launch path. A client-side fix needs a focused
test proving that a pointer over a whitelisted dock surface is routed to that
surface while the launcher retains keyboard focus and outside-click dismissal.
Until that test passes, A1.3 stays blocked and the staged candidate is not for
daily-use promotion.

## Related checks

- A2: `~/.config/hypr/hyprland.lua:260` enables
  `layers.allow_new_top_layers_over_existing_fullscreen` in the owner's
  personal configuration. LockKeys refreshes the bar widget; it does not
  request launcher/bar reveal. Its OSD is separately gated in fullscreen and
  Gaming mode.
- A4: the portable config has no game-specific workspace rule. A safe policy
  needs an explicit opt-in allowlist, a per-output workspace allocator,
  identity-scoped restore/return information and a discoverable notice. No
  class-only rule was added because generic fullscreen windows must remain
  untouched.

## Rollback

Restore the removed patch file and its sequential number only if a later
review demonstrates a separate required behavior. Do not restore it as an
A1.3 fix. Rebuild and audit the complete Noctalia series before staging any
runtime that includes it.
