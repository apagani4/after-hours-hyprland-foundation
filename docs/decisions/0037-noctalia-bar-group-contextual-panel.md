# ADR 0037 — Group-level contextual panel action in the Noctalia bar

## Status

Functional / Experimental. The source patch compiles and its configuration
round-trip is tested. It is not Polished or Accepted, and it is not the
default or login runtime.

## Context

The v5.6 bar already has reusable anchored panels and a reliable lifecycle,
but primary actions are resolved per widget. This makes a visually grouped
system capsule behave as several unrelated controls. A plugin can draw a
widget, but cannot change the native group gesture contract or the bar's
focus/input ownership.

## Decision

Maintain a second, independent patch against upstream `a5444b9`, after
`0001-per-group-capsule-thickness.patch`. Add optional `panel` and
`panel_context` to a capsule group and route a primary click from every group
member through the existing bar panel callback. An explicit group declaration
overrides the member's built-in primary action; non-primary gestures remain
available.

The Observatory seed profile uses `control-center` / `home` as a deliberately
visible demonstration. It is an experimental profile declaration and does
not promote the patched binary or alter the historical shell.

## Alternatives

- Repeating `panel-toggle` actions per widget: compatible, but loses group
  semantics and duplicates configuration.
- A plugin panel: useful for custom content, but cannot make native bar
  members share one primary action.
- A new full-screen overlay: rejected because it would duplicate focus,
  click-outside and fullscreen policy already handled by `PanelManager`.
- A complete runtime fork: rejected as disproportionate for this boundary.
- Localized native patch: selected because it is small, reviewable and keeps
  the existing panel lifecycle.

## Validation and limitation

The exact upstream plus both patches applied cleanly. The modified runtime
compiled in the isolated Meson/Ninja environment; persistence, group-to-widget
propagation, lane override and reconciliation tests passed. A live visual
panel can be opened through the existing Noctalia IPC path, but physical
pointer activation of the new group action was not claimed. Native Settings
does not yet edit the new fields.

## Reversal

Stop the isolated session and run `scripts/noctalia-session.sh restore`.
Remove the two fields from the experimental profile or use the official
runtime. The registered CachyOS runtime, Quickshell and Waybar are unchanged.
