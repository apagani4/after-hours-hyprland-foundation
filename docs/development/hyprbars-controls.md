# Optional Hyprbars window controls

Status: **Experimental**, validated only inside the isolated nested compositor.
The ordinary After Hours session and beta do not load this third-party plugin.
The pinned upstream source is Hyprbars commit
`2e03a09a92ba8b0adcd2840a69d84ffc2174b886` (BSD-3-Clause); the small
After Hours change is independently recorded in
[`patches/hyprbars/0001-owner-bound-window-actions.patch`](../../patches/hyprbars/0001-owner-bound-window-actions.patch).

The current optional layout uses a 36 logical-pixel titlebar and three 24
logical-pixel targets. The patch captures the titlebar decoration's window
address and PID at button press time and substitutes those values into the
fixed command. This keeps the action attached to the clicked window when focus
changes before the asynchronous command starts. `scripts/hyprbars-action.py` accepts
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
to the clicked window. It validates tiled maximize/restore, minimize/recovery
and close through the virtual-pointer path. It also changes an identified
synthetic client to floating and checks the production Window Tools identity
route for maximize/restore and exact geometry recovery; floating button
hit-testing is not claimed because decoration geometry did not agree with the
pointer's observed hit region in the test build. A true-fullscreen target is
sent through the production route and confirmed unchanged, because fullscreen
is neither a titlebar mode nor a maximizable state. The remaining client is
used to check plugin unload, decoration removal, reload and reattachment. A
synthetic GTK CSD dialog is also tested with and without the plugin's documented
`hyprbars:no_bar` rule. The decoration object remains attached, but the rule
hides its rendering/input and releases its reserved top extent; the CSD client
gains that same extent. A separate nested fixture verifies the button path on
a 1920×1080 output at scale 1.25 (1536×864 logical), without a running Noctalia
session whose config reload could reconfigure the test output.

## Boundaries

- The plugin ABI is specific to the installed Hyprland release. The compiled
  artifact stays in the user-owned runtime-development tree and is not staged
  as a required release dependency.
- CSD applications may draw their own buttons. An application-specific
  no-bar rule is supported and tested in the isolated fixture; an application-
  specific rule still requires review before any daily-session use. No global
  CSD exemption is installed.
- Maximize uses Hyprland's maximized state and is not fullscreen. Fullscreen
  clients are refused. Minimize uses the existing recoverable special
  workspace service; exact original tiled geometry is subject to compositor
  layout changes.
- Tiled pointer validation is virtual and nested. Floating window actions and
  true-fullscreen refusal use the exact production service route, not a
  pointer click. These checks do not constitute acceptance in a physical
  daily session.
- A delayed restore can race with Hyprland clearing maximized mode when focus
  changes. The adapter now captures `{window_maximized}` at pointer press and
  passes it with the owner address/PID. Window Tools maps the captured state to
  an idempotent `set` or `unset` action, while still revalidating the exact
  client and rejecting true fullscreen. The nested regression deliberately
  changes focus during the delay and verifies that the owner stays restored
  with its original tiled geometry. This closes the reproduced race in the
  pinned experimental build; it does not constitute physical-session
  acceptance.
- Fractional scale is tested on the pinned plugin in an isolated compositor,
  but not in a complete Noctalia daily session. The Noctalia session fixture
  currently reloads its monitor configuration during startup, so it resets
  dynamically created outputs; this harness limitation is kept separate from
  the plugin-only geometry/input result.

The build procedure and dependency/license boundary are recorded in
[`patches/hyprbars/README.md`](../../patches/hyprbars/README.md). To roll back,
unload Hyprbars in the nested compositor and omit the adapter configuration;
no installed runtime or personal compositor files are changed.

The expanded fixture was rerun against the selected 15-patch private release.
It passed titlebar hover, owner-bound maximize and restore under a delayed
focus race,
tiled and floating maximize/restore with exact geometry recovery when the
owner stays focused for the restore, true-fullscreen refusal,
minimize/recovery, exact close, plugin unload/reload and plugin-only 1.25-scale
input. The restore-under-defocus race is corrected by the press-time state
token and has a dedicated captured regression. The plugin is the pinned
ABI-specific .so in the user's development tree; it is not copied into or
loaded by the normal private beta. These dimensions are an experimental
usability refinement, not owner acceptance.
