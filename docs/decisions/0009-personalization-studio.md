# ADR 0009 — Personalization Studio

## Status

Implemented as the first configurable release; visual identity and schema
details remain open to owner review.

## Context

Phase 06 exposed a small flat JSON file, but the live file was still coupled to
the repository during development and had no user-facing editor, migration,
validation, atomic persistence or profile boundary. The next step is to let a
user configure ordinary shell choices without editing QML, Lua or scripts,
while keeping machine-specific image paths out of portable profiles.

## Decision

Implement Personalization Studio as a focused Quickshell QML overlay opened
from the focused monitor's studio mark or the `after-hours` IPC target. Reuse
the existing shell, theme tokens, QtQuick Controls and QtQuick.Dialogs. Do not
add another framework, daemon or independent application.

Store live state outside Git at the user's XDG configuration path, with an
explicit `AFTER_HOURS_PREFERENCES` override for testing and installation. Keep
`config/personal/preferences.example.json` as the distributable default.

Use a version 2 JSON document with four bounded sections:

- `appearance`: palette, accent, opacity, density, bar position and motion;
- `background`: selected bundled or custom set;
- `components`: visible shell information;
- `hardware`: local per-monitor image paths.

Preferences are normalized on load. The previous flat Phase 06 shape is
migrated. Unknown or invalid values become bounded defaults. Invalid JSON is
copied to a `.invalid` sidecar before defaults are atomically restored.
`FileView` performs the write with `atomicWrites: true`. Portable profile
export clears the hardware paths; import validates the required sections and
preserves the current local paths.

The Studio stages edits locally and exposes Apply, Cancel, Reset and Restore
Defaults. Background selection has real paired previews and invokes the
existing background helper after Apply. Monitor geometry, refresh rate and VRR
remain outside the Studio because they need a separate confirmation and
rollback flow.

## Alternatives considered

- **Continue editing JSON manually:** portable and simple, but inaccessible to
  normal users and unable to express safe preview/cancel behavior.
- **Put all settings in MIX:** fast for a few toggles, but it would overload a
  control surface intended for audio, attention and session actions.
- **Independent GTK/Qt application:** greater process isolation, but duplicates
  tokens, introduces packaging and lifecycle work, and weakens the native
  Quickshell integration.
- **A second settings daemon or framework:** rejected because it adds a
  resident dependency without solving a problem the existing shell cannot
  handle.
- **Direct monitor configuration controls:** deferred because a wrong output
  choice can make recovery harder and is outside ordinary personalization.

## Consequences

The shell gains a bounded, real settings workflow without a resident process.
The initial UI adds memory only while its Loader is active. The live preference
file is no longer a tracked repository state file. Local paths are intentionally
machine-specific and are not portable profile content. The UI currently offers
bundled palettes and sets rather than arbitrary token authoring; a future
configuration UI can extend the versioned schema without exposing command
execution.

The Qt 6.12.0 build versus 6.12.1 runtime warning remains unchanged. The
official Arch/CachyOS Quickshell package is retained; no partial upgrade,
downgrade or source rebuild was performed.

## Verification

The Studio loaded in the live Quickshell 0.3.2 session and was inspected on an
empty two-monitor workspace. Its IPC toggle, launcher fallback and QML reload
were exercised. Further persistence, recovery, profile and performance results
are recorded in the Phase 07 mission report.
