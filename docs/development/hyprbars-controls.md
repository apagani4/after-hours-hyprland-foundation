# Optional Hyprbars window controls

Status: **Experimental**, validated only inside the isolated nested compositor.
The ordinary After Hours session and beta do not load this third-party plugin.
The pinned upstream source is Hyprbars commit
`2e03a09a92ba8b0adcd2840a69d84ffc2174b886` (BSD-3-Clause); the small
After Hours change is independently recorded in
[`patches/hyprbars/0001-owner-bound-window-actions.patch`](../../patches/hyprbars/0001-owner-bound-window-actions.patch).

The patch captures the titlebar decoration's window address and PID at button
press time and substitutes those values into the fixed command. This avoids
a focus race: the pointer may be over one titlebar while focus changes before
Hyprbars' asynchronous command starts. `scripts/hyprbars-action.py` accepts
only maximize, minimize, or close and a validated address/PID pair, resolves
the selected private beta release, then calls the existing
`after-hours/window-tools:minimize` service. That service re-queries the exact
client and verifies that it remains mapped and has the same PID before
performing a window-scoped action. Malformed or stale identities do not fall
back to the active window.

`tests/fixtures/hyprbars_review.py` loads the compiled plugin, starts the
actual isolated Noctalia runtime and Window Tools service, and activates the
controls using a virtual pointer connected only to the nested compositor. The
fixture creates two synthetic clients and keeps the second focused while
clicking the first client's titlebar, proving that the action stays attached
to the clicked window. It exercises maximize/restore, minimize/recovery, and
close, then checks the other client remains unchanged.

## Boundaries

- The plugin ABI is specific to the installed Hyprland release. The compiled
  artifact stays in the user-owned runtime-development tree and is not staged
  as a required release dependency.
- CSD applications may draw their own buttons. An application-specific
  no-bar rule and fullscreen exemption require separate review before any
  daily-session use.
- Maximize uses Hyprland's maximized state and is not fullscreen. Fullscreen
  clients are refused. Minimize uses the existing recoverable special
  workspace service; exact original tiled geometry is subject to compositor
  layout changes.
- Pointer validation is virtual and nested. It does not constitute
  acceptance of the controls in a physical daily session.

The build procedure and dependency/license boundary are recorded in
[`patches/hyprbars/README.md`](../../patches/hyprbars/README.md). To roll back,
unload Hyprbars in the nested compositor and omit the adapter configuration;
no installed runtime or personal compositor files are changed.

The same real-pointer fixture was rerun against the current 15-patch private
release runtime. It passed titlebar hover, the delayed focus-race action,
maximize/restore, minimize/recovery and exact close. The tested plugin remains
the pinned ABI-specific .so in the user's development tree; it is not copied
into or loaded by the normal private beta release.
