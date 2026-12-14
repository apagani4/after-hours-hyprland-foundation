# ADR 0060 — Focus Hint for workspace navigation

Status: Functional / Experimental; owner visual acceptance pending.

## Context

The five profiles used the native regular workspace pills. In an empty
desktop they were readable, but on a working desktop they contributed little
context: the user saw a number without a compact indication of the focused
application. Filling the bar with a task list would add density and duplicate
the dock.

## Decision

Use Noctalia's native `focus_hint` workspace style in all five After Hours
profiles, keeping labels and the focused application icon enabled. Restrict
the visual focus highlight to the output with keyboard/pointer focus. The
workspace widget remains the navigation authority; the dock remains the
application and window authority.

This adds state-dependent context without a new plugin, daemon, runtime patch
or settings writer. The style is reversible through the native
`[widget.workspaces]` options.

## Alternatives

- Keep regular pills: clearer in isolation, but less informative while using
  applications.
- Add `active_window` to every bar: rejected because the compositor-global
  title can duplicate across outputs.
- Add a taskbar or more statistics: rejected because it duplicates the dock
  and increases resting density.

## Validation

The five-profile matrix and the complete everyday route passed in the nested
compositor. Full-resolution captures show the compact focused-app indicator
with applications open and no additional resting content on empty desktops.

## Rollback

Remove the five `[widget.workspaces]` tables or set `style = "regular"`.
No native settings or user widget positions are rewritten.
