# 0081 — Dock pointer routing with a fullscreen launcher remains blocked

**Date:** 2026-12-19
**Status:** Superseded by ADR 0082; the historical surface attribution was incorrect

## Context

The fullscreen launcher series must preserve the compositor's true-fullscreen state while allowing intentional pointer use of the top bar and dock. The existing nested fixture covered a normal workspace beside a retained fullscreen workspace and bar clicks while the launcher was open, but it did not directly prove a dock app click under fullscreen.

## Evidence

On two synthetic 1920×1080 outputs (`Review-A` at `[-1920, 0]`, `Review-B` at `[0, 0]`) with an XWayland fullscreen client:

- A normal workspace on `Review-A` remained interactive while another workspace retained `fullscreen: 2`; bar hover and click opened the launcher.
- With the launcher over tiled fullscreen on `Review-A`, bar hover and click closed it. The other output's layer state did not change.
- With floating XWayland fullscreen on `Review-B`, the dock icon visibly responded to pointer movement, but clicking it closed the launcher without launching the synthetic app.
- Diagnostic logging showed four interactive shell surfaces in the focus-grab whitelist. The dock button event carried a `wl_surface` pointer absent from the dock's `m_surfaceMap`; Hyprland then cleared the focus grab. The precise surface owner and compositor hit-test path remain unidentified.

The visual evidence is in `$XDG_STATE_HOME/after-hours/previews/fullscreen-input-0019-2d77c71-xwayland/`. `a1-dock-hover.png` shows the pointer over the Kitty dock icon while the launcher is open; the fixture then fails at app launch.

## Decision

Keep `0019-prepare-launcher-surfaces-before-focus-grab.patch` as an experimental ordering hypothesis only. It synchronously updates dock reveal state and creates the focus grab after the launcher-open callback. The full Meson suite passes, but the dock-click reproduction still fails, so this patch does not close the regression. Do not treat the runtime as ready for daily use or promotion.

Do not move to the new appearance block until a follow-up identifies the actual pointer target and makes the dock's app action receive the click without breaking outside-dismiss behavior. A generic layer raise or another global click shield is not justified by this evidence.

## Rollback

The experiment is isolated in patch 0019 and `tests/fixtures/fullscreen_pointer_routes_review.py`. A future maintainer can omit patch 0019 from a candidate by reverting that local commit and replaying the Noctalia series from the pinned upstream revision. The test fixture should remain available as a regression reproduction until the dock click passes on both negative- and positive-origin outputs.

## Correction recorded 2026-12-19

The earlier claim that the button event targeted an unknown surface outside
`Dock::m_surfaceMap` was disproved by a client-side Wayland trace. The button
arrives on the `noctalia-panel` root surface; the dock root is present in both
the map and the focus-grab whitelist. See ADR 0082 for the corrected evidence
and the decision to remove patch 0019.
