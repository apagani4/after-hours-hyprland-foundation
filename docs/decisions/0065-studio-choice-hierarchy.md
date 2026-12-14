# ADR 0065 — Give STUDIO choices visual hierarchy without changing its authority

## Context

STUDIO already had real wallpaper samples, layout diagrams and an explicit
Applied/Draft distinction. At 931×511, however, the choice rows still read
like a compact form: the image was small, the palette was not visible in the
choice itself, and the state distinction depended mostly on a text label.

## Decision

Keep the existing plugin surface and transaction model, but strengthen the
choice tile as a visual object:

- use a larger local image or layout diagram;
- show a small palette strip on color choices;
- use a restrained status marker for Applied and Pending;
- keep the selected border and the existing scroll viewport;
- size the cards so the first three choices remain readable at 931×511.

This changes presentation only. Settings remains the authority, and the
allowlisted palette, wallpaper and bar/dock operations, journal, rollback,
favorites and widget preservation are unchanged.

## Alternatives considered

- A separate Studio application: rejected because it would duplicate native
  settings and create another persistence authority.
- Larger cards without a content budget: rejected because the compact tested
  viewport would hide the third choice and make comparison worse.
- Decorative gradients or generated illustrations: rejected; the samples
  remain real local artwork or structural diagrams.

## Verification

The isolated Studio review was rerun at 931×511 with Spanish labels. It
exercised pointer selection of Paper, Apply, an interrupted second operation,
restart, recovery, favorite preservation and widget preservation. The first
run exposed a stale pointer coordinate after the card height changed; the
fixture was updated to target the current Paper tile and the rerun passed.

Classification: Functional / Experimental pending owner artistic review.
