# ADR 0075 — Make optional Hyprbars maximize actions state-aware

Status: Functional in the isolated pinned build; Experimental pending physical
owner acceptance.

## Context

The optional Hyprbars adapter already bound actions to the decorated window's
address and PID at pointer-press time. A delayed restore exposed a race: when
the target lost focus, Hyprland cleared its maximized state before the
asynchronous Window Tools request ran. A state-dependent toggle then
maximized the window again instead of restoring it.

## Decision

Extend the local patch to the pinned Hyprbars source with a literal
`{window_maximized}` substitution, computed from the clicked decoration
owner's internal fullscreen mode at button press. The adapter sends this
0/1 snapshot with the same address/PID identity. Window Tools maps the
press-time state to an explicit idempotent operation (`0` → maximize/set,
`1` → restore/unset), re-queries the client and validates its current address,
PID, mapping and supported state before dispatch. Requests without this token
retain the existing state-based fallback for internal callers. True fullscreen
remains refused.

Hyprbars remains a separately compiled, ABI-bound, opt-in experiment. It is
not copied into the private release, loaded in the personal compositor or
enabled at login.

## Alternatives considered

- Keep the toggle: rejected because the reproduced focus race can invert the
  intended result.
- Dispatch solely from the current focus: rejected because focus can change
  after a titlebar press and would act on the wrong window.
- Pass only the desired target state: not selected; the small 0/1
  press-time-state token maps directly to the control's intended inverse and
  preserves a simple, auditable adapter contract.
- Load Hyprbars in the ordinary beta: rejected; the plugin is third-party and
  ABI-sensitive and still lacks physical owner acceptance.

## Validation and rollback

The nested fixture delays helper dispatch, clicks a synthetic tiled client's
titlebar, verifies normal→maximized, then clicks restore and deliberately
focuses a second synthetic client before the delayed request runs. It verifies
the owner remains normal with its original tiled geometry. The same fixture
also exercises floating maximize/restore through the production identity
route, true-fullscreen refusal, minimize/recovery, exact close, plugin
unload/reload and CSD exemption. Tests run only in the verified nested
compositor; no personal compositor input is sent.

Rollback by restoring the previous repository patch/helper/service versions
and rebuilding the plugin from the pinned upstream tree. The ordinary private
release and official runtime are unchanged.
