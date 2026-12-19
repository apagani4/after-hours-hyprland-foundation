# ADR 0080 — Scope shell input and focus grabs to interactive surfaces

## Context

The 0017 fullscreen click-through policy treated any foreign fullscreen
toplevel on an output as if the active workspace were fullscreen. A game left
on workspace 1 could therefore keep the bar click-through on workspace 2.
During a launcher focus grab, Noctalia whitelisted bar surfaces but not dock
surfaces. The dock could receive the click after the grab cleared, while
pointer entry and hover had already been intercepted.

Caps/Num/Scroll Lock changes use `LockKeysOsd` directly. They do not call the
bar reveal API. An OSD over a true-fullscreen output can still wake a visible
layer and interrupt direct scanout, so lock-key OSDs are suppressed on the
focused output while its active workspace is fullscreen and in the explicit
After Hours Gaming session mode. The normal desktop OSD remains enabled.

## Decision

- Determine fullscreen input suppression and voluntary promotion from the
  active workspace on that output. Do not use the global foreign-toplevel
  fullscreen query for this policy.
- Keep the fullscreen closed state click-through. When a launcher opens on
  that output, restore normal bar/dock input through their existing reveal
  paths; the dock reveal state remains part of its input-region calculation.
- Whitelist both bar and dock surfaces in Noctalia's Hyprland focus grab so
  hover and activation events reach the interactive surface beneath a panel.
- Suppress only lock-key OSD events while the focused output is true-fullscreen
  or the After Hours session explicitly exports Gaming mode. Volume and other
  OSD kinds retain their existing policy.

## Alternatives considered

- Keep using `fullscreenOnOutput()`: rejected because it includes fullscreen
  toplevels on inactive workspaces and reproduces the reported WS 1/WS 2 bug.
- Force bar/dock input regions full on every workspace: rejected because the
  fullscreen client would lose the established click-through protection.
- Whitelist every shell surface without identifying dock surfaces: rejected
  because it obscures the ownership needed for focus-grab lifetime and can
  leave unrelated overlays interactive.
- Disable all OSDs in Gaming: rejected; the change is limited to lock-key OSDs.
- Automatically minimize games on Alt+Tab: rejected pending a tested
  per-application policy; it can disturb Vulkan/DXVK, fullscreen restore, VRR,
  or games that are not configured by the owner.

## Validation and limits

The numbered patch is replayed from the pinned Noctalia v5.6.0 upstream commit.
Meson tests cover the lock-key OSD policy. Nested Wayland and XWayland tests
must verify workspace-scoped input, launcher bar/dock hover, and the Gaming
suppression before this decision is considered Functional. No physical game,
VRR or frametime measurement is part of this decision.

## Rollback

Remove `0018-active-workspace-shell-input.patch` from the numbered patch
series, rebuild from the preserved upstream tag, and stage that build in a
separate review root. Do not overwrite or delete earlier releases.
