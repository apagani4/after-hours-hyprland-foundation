# Display arrangement drag and swap controls

## Decision

Use Noctalia v5.6.0's declarative `ui.dragSource()` and `ui.dropZone()` APIs for
cardinal display placement. Keep an explicit `Intercambiar` action for swapping
two selected outputs, and retain the existing reversible preview transaction
with its timeout, Keep, Revert, and Undo paths. Fine pixel offsets remain
available behind a small disclosure control.

## Context

The display panel's fixed footer overflowed at compact sizes, and the previous
arrangement controls duplicated state across a footer action and a body action.
The pinned v5.6.0 declarative UI documentation explicitly supports drag sources,
drop zones, payloads, and callbacks for panels; the drop callback intentionally
has no pointer coordinates. A native drag interaction is therefore available
without an invented canvas or compositor-specific pointer script.

## Consequences

- The footer contains at most three actions. Refresh is in the header.
- The diagram previews a cardinal placement before it changes the layout.
- A swap applies only the two selected active outputs and uses the same
  confirmation transaction as other layout previews.
- Fine pixel adjustment is discoverable but does not occupy space until opened.
- The panel remains `Functional`; physical monitor combinations still need
  owner review before `Accepted`.

## Validation and rollback

Pointer tests use `scripts/nested-review.sh` and synthetic outputs, including a
negative origin and the compact 931×511 geometry. Revert the local phase commit
to restore the prior panel and helper; no personal display or Hyprland settings
are modified by this decision.
