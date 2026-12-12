# ADR 0044 — Visual language and everyday field guide

## Status

Functional / Experimental. The owner has not approved the artistic direction
as final.

## Context

The product review of `bb26451` found a technically capable but visually
conventional shell. The main everyday gap was not another missing service: a
new user could launch the temporary Noctalia session but had no clearly
labelled route to the actions already available in the native shell. STUDIO
also described its applied state and a pending selection too similarly at the
top of the panel.

The existing Noctalia services, launcher, Control Center and Settings remain
the correct owners of those capabilities. Duplicating them in a second shell
or a persistent daemon would increase visual and architectural debt.

## Decision

Add one small, labelled `Guide` bar widget and one native Noctalia panel to the
existing `after-hours/ambient-instrument` plugin. The panel groups real actions
by task:

- Open: launcher, terminal, files and browser.
- Move and focus: previous/next workspace, native window switcher and close the
  focused window.
- Tune the session: audio, notifications, clipboard, Settings and STUDIO.
- Keyboard: the current Hyprland assignments used by the experimental profile.

Actions use Noctalia's native panels or fixed, reviewed argument vectors. The
workspace and window-switcher routes use Noctalia's native IPC; close remains a
fixed reviewed `hyprctl` route because v5.6 exposes no equivalent close command
through the public message surface. The Settings route uses Noctalia's general
`settings-open` IPC command rather than
the plugin-only `openSettings()` helper. The panel never evaluates
user-provided command text, never writes preferences and never competes with
Settings. It reports a small amount of live state so that the route map is
grounded in the actual compositor and current profile.

The five creative profiles seed native Control Center shortcuts for audio,
media and clipboard. The `Guide` widget is fully qualified by plugin id and is
therefore not confused with an unqualified local widget.

STUDIO now presents two explicit lines: `Applied · ...` for the persisted
native values and `Draft · ...` for staged choices. With no staged choices it
says `No draft selected`. This corrects the misleading state without changing
STUDIO's one-way authority model or its rollback implementation.

## Alternatives considered

1. Add more permanent labels to the bar. Rejected: it increases the visual
   noise and still does not provide grouped actions or a keyboard explanation.
2. Build a second launcher/settings application. Rejected: it would duplicate
   mature Noctalia services and create a competing preference writer.
3. Use a user-editable command field. Rejected: it is unnecessary for the
   first-use journey and increases the risk of arbitrary command execution.
4. Put the guide only in documentation. Rejected: the problem is discovery in
   the real desktop, so it needs a visible, reversible route in the shell.

## Validation boundary

Static repository validation checks the manifest, plugin API, fixed action
routes, profile entries, shortcut types and absence of dynamic execution APIs.
The panel is intended for the isolated nested Hyprland session. A physical
pointer/keyboard acceptance pass remains owner-only; no global input injection
is used against the personal session.

The guide is not a complete accessibility implementation. Its keyboard list
is synchronized with the current portable Hyprland configuration, but users
with custom bindings must still consult their own configuration. Missing
applications report a native notification rather than silently changing the
session.

## Reversal

Remove the `Guide` widget from a profile, or restore the previous plugin tree
and profile backups in the isolated XDG state directory. The official runtime,
historical Quickshell/Waybar shell and native Noctalia Settings are unchanged.
