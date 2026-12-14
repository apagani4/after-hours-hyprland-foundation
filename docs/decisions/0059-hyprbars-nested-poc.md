# ADR 0059 — Hyprbars controls remain a nested experimental POC

Status: Experimental; not bundled in the private release.

## Context

Traditional minimize, maximize/restore and close controls remain a requested
everyday affordance, but Hyprland 0.57.2 does not provide them as a native
window decoration in this project. The pinned Hyprbars source is a third-party
compositor plugin and must not be loaded into the personal compositor without
separate approval.

## Decision

Fetch and compile only the pinned upstream revision
`2e03a09a92ba8b0adcd2840a69d84ffc2174b886` in the user-owned runtime
development tree. The official Makefile builds it against the installed
Hyprland 0.57.2 headers and does not require an administrative install. The
BSD-3-Clause license is retained in that external source tree.

The repository adds only `tests/fixtures/hyprbars_review.py`, which loads the
verified `.so` inside `nested-review.sh`, configures close and maximize
buttons through the runtime's Lua API, checks the `Hyprbar` decoration and
optionally clicks close using the isolated virtual input tool. The fixture
requires exact synthetic-client identity and never sends input or IPC to the
personal session.

Hyprbars is not copied into the release, not enabled by any profile, and not
loaded by the session launcher. The POC demonstrates close and maximize
actions, but not a safe minimize implementation; the existing After Hours
window-tools service remains the separate recoverable minimization path.

## Alternatives considered

- Bundle Hyprbars for every user: rejected; it is an external ABI-sensitive
  plugin and would add a compositor dependency without owner acceptance.
- Fake title buttons in Noctalia: rejected; a surface cannot provide reliable
  decoration hit regions for the focused client.
- Implement minimize through a title button now: rejected until the action,
  origin retention and topology recovery are integrated and separately
  reviewed.

## Validation and rollback

The pinned source compiled with `make` using the existing `pkg-config`
dependencies. The nested fixture passed plugin load, real decoration,
full-resolution capture and an isolated close click. Unload and nested
supervisor cleanup completed. Remove the external build tree and omit the
fixture invocation to return to the prior product boundary; no release or
personal compositor state is changed.
