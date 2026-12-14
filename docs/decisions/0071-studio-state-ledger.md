# ADR 0071 — STUDIO composition state ledger

- Status: Functional / Experimental; visual acceptance pending.
- Date: 2026-12-14.
- Scope: `after-hours/ambient-instrument:theme_picker_panel`.

## Context

STUDIO already kept palette, wallpaper and bar/dock disposition independent,
but its applied state was presented as one long summary line above the tabs.
That made the three decisions harder to compare and repeated information that
was also present in the choice tiles. The screen still worked at 931×511, but
the state hierarchy remained closer to a conventional form than to a visual
composition tool.

## Decision

Replace the combined summary line with three compact state chips: Colors,
Wallpaper and Bar and dock. Each chip reads the actual native applied value or
the pending selection, shows an explicit Applied/Draft state and uses the
existing semantic accent only for pending changes. The transaction model,
allowlist, journal, rollback and Settings authority remain unchanged.

The chips are deliberately compact so the 931×511 viewport keeps the visual
tiles, scroll area and Apply/Discard footer accessible. No new settings writer
or visual-only option was added.

## Alternatives considered

- Keep the slash-separated summary: rejected because it was difficult to scan
  and visually joined unrelated decisions.
- Add a new full preview editor: rejected; the existing Review section and
  native transaction flow already cover that responsibility.
- Use three large cards with duplicate previews: rejected; it would consume
  the narrow viewport and repeat the choice tiles.

## Validation and rollback

The STUDIO fixture was rerun at 931×511 with real pointer selection, Apply,
interrupted transaction, restart and Undo recovery. Rollback is the ordinary
Git revert or removal of the state-chip presentation; persisted native values
and the transaction journal format are unchanged.
