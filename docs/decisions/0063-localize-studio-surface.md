# ADR 0063 — Localize the STUDIO surface with the native plugin catalog

Status: Functional / Experimental; owner visual acceptance pending.

## Context

Noctalia Settings and the After Hours Guide already followed the selected
language, but STUDIO kept its tabs, status labels, actions and recovery
messages in English. On the Spanish desktop this made the personalisation
surface feel like an unrelated prototype and weakened the distinction between
the applied state and the pending draft.

## Decision

Keep STUDIO as the existing plugin surface and use Noctalia's native
`noctalia.tr` catalog for its own copy. Add English and Spanish keys for:

- section navigation and layout names;
- Applied, Draft and Pending state labels;
- preview explanations and independence guarantees;
- Apply, Discard, Undo, recovery and Settings actions;
- validation and partial-rollback feedback.

Product names such as Viaduct, Paper and Studio remain unchanged. No new
settings authority, persistence format or runtime patch is introduced.

## Alternatives considered

- Leave STUDIO in English: rejected; the mixed-language surface was visible
  in ordinary use and made recovery state less clear.
- Translate strings inside the Lua file: rejected; it would bypass the
  plugin catalog used by Guide and Displays and complicate future locales.
- Translate all upstream Noctalia text in this change: rejected; native
  Settings already owns that scope and the task is limited to After Hours
  copy.

## Validation and rollback

Both translation files parse as JSON and repository validation passes. The
next nested STUDIO capture must verify the Spanish catalog at 931×511 together
with the existing pointer Apply and interrupted-recovery path. Rollback is a
release rollback or reverting this commit; settings and the transaction
journal format are unchanged.
