# Private Alpha to Beta Candidate

This log records the last verified state and the next executable check. Use
the owner's external development brief and AGENTS.md when resuming. Keep
local reports, session data, screenshots and build trees outside Git.

## Starting point

The clean experimental worktree started at `09b512a`. Historical main remains
at `d2a7b37`. Noctalia 5.6.0 is opt-in. The registered release matches the
recorded SHA-256 `f60e8f205ae51e271a84c49198bc580e5271f5c2d04fd948492b979698b44863`.
The clean upstream checkout and the seven-patch source both point at
`a5444b9a2c2bc7c1aed5c59298a268e45de14055`. The two persistent header
fingerprints and working diff match the previous build record. Keep the
official package, experimental registration, historical shell and recovery
services separate. The Quickshell/Qt mismatch remains open.

Earlier evidence includes the metadata overview and Guide at 931×1040,
Studio's clipped footer at 931×511, a real multi-page gallery, and
Viaduct/Paper with applications. These are comparison points only. The last
fixture exercised dispatchers directly rather than the plugin's input path.
The existing harness takes the last sorted signature and inherits the host
runtime directory. Do not send input or mutations through that discovery path.

## Work queue and handoff

| Priority | Scope | Validation required |
|---|---|---|
| A | Runtime provenance, upstream golden, isolated test harness | Reapply every patch, compare against clean build, verify socket owners, child-only clients, input and outputs |
| B, C | Everyday use, dock gallery, workspace navigation | Real selection, focus, cancellation, safe actions and geometry across outputs |
| D, E, I | Visual review, Guide, Studio and accessibility | Adaptation, keyboard, applied vs draft, recovery, no lost preferences |
| F, G | Application integration, services and media | Isolated app profiles, dark/light, MPRIS lifecycle, service ownership |
| H | Stability and resource use | Repeated measurements, hotplug and fullscreen, recovery |
| J, K | Local staging, update, rollback, private beta assessment | Clean isolated journey, release evidence, checks, product gaps and handoff |

## A · current checkpoint

Last stable isolation commit `b339f5f`. The seven-patch replay matches the
previous release diff. The clean tag reproduces the same five shorter
decimal strings with toml++ 3.5.1 as the previous build. All 158 lines
decode identically in an independent TOML parser. Test-only 0008 pins both
the exact 3.5 spellings and the original decoded values. Release rebuilt
in the external beta-candidate build tree. Meson 207/207 on the private bus.
Independent replay, configuration, 104 assets and dynamic linking checked.
Artifact SHA-256 `c914ac449a8dbd67603e2865ee5d79a42e3f6650c7df1dec65bf614bc9d60772`.
No replacement of the prior release or the official registration.

The private runtime root and no-activation D-Bus passed boot, child socket
peer checks and a three-client baseline including address-specific focus
and close. Two virtual outputs, negative origin, transform 1 and scale 1.25
worked.
Negative checks rejected a wrong signature, bus, display, XDG state root,
socket PID and stale click. A rotated fractional output yielded a real
2560×1440 image. See [the review procedure](nested-review.md).
Runtime tooling commit `9336e3c` is the release baseline. The first
09b512a comparison uses the legacy fixture, wallpaper off and IPC panel opens.
The real launcher now resolves matching bundles, checks ownership and
restores typed compositor options. Both session-recovery runs passed on
two outputs, including interruption and later preference preservation.
No live handover, login changes or owner profile edits.

## B/C · spatial and application review

Session ownership commit `7dc768e`. Firefox, Dolphin, Kate, Kitty,
Alacritty and Zenity all appeared as real clients inside the privately
networked, Bubblewrap-isolated application fixture. Current spatial review
captures are under `beta-candidate/spatial-development/v2`. Viaduct at
1366×768 and portrait 1080×1920 (physical, scale 1.25) passed.
The map uses measured geometry and separate states for selected, focused
and visible workspaces. Pointer and keyboard exercised the bar entry,
focus, movement to a different output, Escape and exact close. The terminal
did not receive navigation input. No image captures are scheduled by the map.

Spatial implementation commit `6485996`. Guide now has browsable sections,
installed application roles, current Hyprland bindings and localized
English/Spanish strings. Private launcher entries make Guide, Studio and
Overview discoverable with a saved bar. The everyday fixture passed pointer
and keyboard search, Firefox, Terminal, Files, Audio, Notifications and
Overview at 1366×768. Its screenshots are in
`beta-candidate/everyday-development/v1`. No physical input was inferred.

Guide commit `1a8365b`. Grouped Kitty showed two real thumbnails and
intercepted keyboard navigation without delivering input to the terminal.
Studio's compact actions now fit at 931×511. The real runtime test stopped
between a theme-mode write and the palette write, restarted, and recovered
the previous mode with the saved favorites and widgets intact. The journal
checks the current effective value before undo. Native IPC can materialize
an override for a previously inherited value. It has no reset-key operation.

Studio recovery commit `f439a24`. The real application of twenty changes
combined Paper colors, Observatory wallpaper and the left dock. A later
draft alignment fix holds the navigation row in place when a draft appears.
Commit `a7626ac` adds local staging. The clean stage/update/rollback test
passed from `a7626ac` with the eight-patch runtime to `bfb9f0b` with the
ten-patch runtime. It retained favorites, widget layout, and dock size.

The ten-patch build from `a5444b9` passed 207/207 Meson tests. Runtime
SHA-256 `2f1c691eaf507cf27835d6a40235ea16e65e92812e94e9d8dfd80317a131cbba`.
The media controls use the mirrored MPRIS capabilities and tick once per
second only while open. The isolated test showed encoded local artwork and
proved pause/next over the bus. Gallery pointer/keyboard, stale-client and
multi-output checks passed on release 10. The isolated PipeWire graph
proved output volume and a default-device change. Clipboard, notification
and fullscreen test passed on release 10 as well.

Commit `40a54e7` adds per-launch Kitty and Alacritty colors. Verified with
simultaneous Paper and Viaduct terminals, using the same synthetic archive.
The host templates' service-wide Kitty signal and GTK preference writes
remain outside the session integration.

## Final candidate checkpoint

The UI revision `5e8cf05` and release 10 passed the full isolated review.
The prior staged release with eight patches was the update and rollback
control. The ten-patch release opened Guide and Overview from the packaged
bar through actual input. Live Settings, Clipboard and Studio routes passed.
Matched CPU, RSS and PSS samples include idle, occupied, overview,
fullscreen and multimedia. A second sampler covers gallery capture.

The retried Overview close test passed in a dedicated session. Studio's
interrupted apply and three-category draft ran again on release 10.
Ambient Instrument rendered both modes and returned to idle. Haruna played
a local test file and received the MPRIS pause. Its video decode warning
still appears in the isolated player. The synthetic MPRIS test covers
capability changes and artwork independently. Guide's shorter Spanish
launch label fits at 960×540 with 115% text and high contrast.

Interrupted test runs left two isolated compositors. Their PID, ownership,
private root and all three listening sockets were checked before teardown.
The review supervisor now gives direct children a Linux parent-death signal.
A pidfd-based test killed the verified supervisor and observed the child's
exit. Final session recovery again passed all nine decoration values,
runtime crash, supervisor interruption, stale PID and digest rejection and
preservation of later edits and the official registration.

Continue from the [candidate audit](../audit/private-beta-candidate.md).
The remaining product gates are physical acceptance, capture-disabled
review, assistive technology, target hardware and a clean second platform.
Keep historic evidence, the official runtime and the previous staged
release available. The owner's independent review is still pending.

## Everyday controls checkpoint

The owner tried staged `6c22797` and approved continuing in the same
direction. General acceptance remains separate from physical and artistic
review. The branch preserves that release and the official package.

- `bf33c14`, `919fc1e`: detached staged launch with private logs and a verified
  terminal hangup and failure recovery route.
- `e6cecf7`: temporary standalone Super binds with opt-out. `1b56545`,
  `a66750d`: dock reveal and progressive, adaptive Settings.
- `5671385`, `e399482`, `5ac7c68`: physical output position preview and
  rollback, exact maximize and restore, and interactive regressions.
- `21c9c98`, `628379f`, `de99408`: input verification, maximized geometry,
  audio fixture readiness and stable overview controls.

Reproducible runtime `everyday-release-v13` on upstream `a5444b9`.
SHA-256 `4a39ceadd29b2b9556121a06d2cba72ea4a47607978af8c479b1ca209d5de867`.
207/207 Meson tests in private Wayland/D-Bus.
[ADR 0050](../decisions/0050-everyday-session-and-desktop-controls.md)
documents lifetime and output writes. Pending user review includes physical
output changes, optional title bars with separate plugin approval, recoverable
minimization and deliberate widget repositioning. Continue from the local
report and the latest verified evidence index.

Final staged comparison uses `d2c95cac25aa-4a39ceadd29b`. The update
and rollback fixture preserved favorite apps, dock size and widgets. The real
Fish/PTY fixture verified request/confirmation, runtime failure, inner
supervisor failure and independent recovery after loss of the detached parent.
`c141dd6` adds verified external display edit protection and the native
widget clone placement trip through Done and restart. The external writer
test kept the user's new arrangement and rejected the obsolete preview token.

Persistent evidence index `after-hours/previews/everyday-controls/d2c95ca`
relative to XDG state. `latest` points there. Its image manifest includes
both runtime and configuration revisions. The live private-beta selection
stays on the existing release until the owner stages and activates this one.

## Window management and persistent display checkpoint

This checkpoint began at `3035910`. The local `after-hours/window-tools`
plugin is an original, opt-in Functional/Experimental implementation: it uses
the Hyprland special workspace `special:after-hours-minimized`, bounded origin
metadata in the plugin data directory, exact address/PID checks, dock/Guide
recovery and a metadata fallback when a window disappears. The isolated
fixture covered one and two clients, panel rendering, restore to the original
workspace, restore-all and stale-client cleanup. No personal client or
compositor was used.

The display helper now supports an explicit position-only saved arrangement in
`$XDG_STATE_HOME/after-hours/display-layout.json`. Save is user-initiated;
reapplication is a 15-second preview with the existing watchdog and Keep/Revert
protocol. Connector names and immutable output capabilities are checked before
the layout is applied. There is no automatic login application and no writer
for modes, refresh, scale, orientation or workspace assignment.

The runtime remains Noctalia v5.6.0 upstream `a5444b9`, with the complete
13-patch release `everyday-release-v13` preserved separately. Patch replay for
the current tree produced series hash
`d6df11bf88c827eba514d0eb90e66f6b1a149883ef008010704b2c55d75cd39f`; this
does not replace the registered official CachyOS runtime. Traditional title-bar
buttons remain pending because Hyprbars is an uninstalled third-party
compositor plugin requiring explicit permission and a matching build.

## Window management and release handoff

Commits `d204d7c` and `4e2071b` add the original opt-in
`after-hours/window-tools` plugin. It provides recoverable minimization through
an isolated special workspace, bounded origin metadata, exact address/PID
validation, dock/Guide access, restore-all and stale-client cleanup. The
feature remains Functional / Experimental; it is not a title-bar substitute
and does not promise tiled-geometry restoration after topology changes.

Commits `c0e1158`, `0852436` and `b427a65` harden the private release fixtures
to select baseline revisions compatible with each audited artifact instead of
trusting historical directory names or stale hashes. The final nested release
review passed clean stage/start, update, user-state preservation, rollback,
Fish hangup survival, runtime and supervisor recovery, and manual restore.
The final everyday review passed Guide, launcher search, Terminal, Files,
Audio, Notifications, Clipboard, Settings, Studio and Overview. The final
minimization review passed exact restore, restore-all and stale-client cleanup;
the display reviews passed explicit save, compatibility checks, confirmation
preview, watchdog restoration, fractional/rotated output handling and
external-writer protection.

The current audited runtime is `everyday-release-v13`, Noctalia v5.6.0 on
upstream `a5444b9`, with thirteen patches, build id
`aeea50387db35bd07f101ebd46acdc818c91dcd5` and runtime digest
`4a39ceadd29b2b9556121a06d2cba72ea4a47607978af8c479b1ca209d5de867`.
The current replay/source-diff hash is
`d6df11bf88c827eba514d0eb90e66f6b1a149883ef008010704b2c55d75cd39f`.
Persistent evidence for the final nested review is under
`after-hours/previews/window-management/b427a65/final`; `latest` points to
that directory. The personal session was not used for input or mutation.

## Continuation · reload-safe Super and native screen settings

The verified release remains `everyday-release-v13`, Noctalia v5.6.0 on
upstream `a5444b9`, with runtime digest
`4a39ceadd29b2b9556121a06d2cba72ea4a47607978af8c479b1ca209d5de867` and the
thirteen-patch source diff recorded above. The personal session was not used
for input or mutation.

The opt-in Super launcher now listens to Noctalia's compositor reload event.
It rechecks real standalone binds, preserves conflicts, avoids duplicates and
replays only the verified session-scoped Lua source. `super_reload_review`
passes reload, focus, Escape and duplicate-guard checks. The ordinary
everyday fixture remains separate because a Hyprland reload intentionally
rebuilds virtual outputs and invalidates stale geometry.

The display helper accepts saved schema version 1 and writes schema version 2
with supported mode, scale and transform. Position previews retain the
Wayland output-management path. Native previews use the isolated Lua monitor
API, exact post-apply checks, logical-overlap validation and an attempted
rollback. `display_settings_review` passes fractional scale, rotation,
confirmation, persistence, saved reapplication and fail-closed invalid
mode/scale input. The existing position UI, persistence and watchdog fixtures
also pass after the new panel controls were added.

Persistent current evidence is under
`after-hours/previews/window-management/next-super-reload/`; successful native
display evidence is `display-settings-final`, successful Super reload evidence
is `super-reload-final`, and the display UI regression is `display-controls-3`.
Intermediate failed captures are retained for diagnosis but are not product
evidence. Workspace assignment remains read-only and Hyprbars remains
uninstalled and permission-gated.

## Final continuation handoff · `13e4424`

Commit `13e4424` clarifies orientation labels in the Displays panel and was
validated by reopening the real panel in the nested compositor. The current
persistent evidence pointer is `after-hours/previews/latest`, resolving to
`window-management/13e4424/final`. It includes the launcher/dock Super route,
Overview actions, Super after reload, the staged Overview and the scrolled
native display settings surface.

The release was prepared without touching the active default beta prefix. A
separate user-owned prefix is staged as
`13e44247852d-4a39ceadd29b`, with its profile stopped and ready for an
explicit `beta-stage.py start --root ... --profile ...`. A read-only status
check confirmed the existing default prefix remains the owner's supervised
`d2c95cac25aa-4a39ceadd29b` session. No nested process remains.

## Desktop craft continuation · lifecycle and profile boundaries

The current checkout adds an explicit `recover-stale` route to the private
launcher. It refuses a record from the current compositor, scans for processes
carrying the recorded old Wayland identity, verifies any recorded Noctalia
PID and removes only matching window-treatment/Super markers. It does not
restart services. Restore is now idempotent when a managed user unit is already
active, avoiding the previous false recovery failure observed with SwayNC.

`beta-stage.py migrate` provides a narrow stopped-profile transition between
private prefixes. It validates user-owned native Noctalia TOML, creates a target
backup, rewrites only exact staged-release asset paths and excludes caches,
histories, clipboard data and STUDIO in-flight state. The migration and stale
cleanup fixtures pass in disposable profiles; the old default profile was not
mutated.

Current visual status was rechecked after restart with release
`13e44247852d-4a39ceadd29b` and the real STUDIO fixture at 931×511. Applied and
Draft states, pointer Apply/Discard, interrupted apply recovery, restart,
favorite preservation and widget preservation pass. The current compact STUDIO
capture has no clipping; the older `4487e55` label concatenation remains a
comparison artifact, not a current defect. Paper remains a preserved visual
reference and no new palette replaces it.

The new release is not activated in the default prefix. The official runtime,
historical shell and existing `d2c95cac25aa-4a39ceadd29b` release remain
available for recovery. See [ADR 0053](../decisions/0053-desktop-craft-lifecycle-and-profile-migration.md).

## Desktop craft final review · private beta continuation

The final local source tip adds a small, evidence-driven overview refinement:
workspace rail tooltips no longer cover the overview content when the pointer
rests on the activating row, and the isolated spatial fixture waits for the
panel transition before capturing. The earlier partial `02-spatial-overview`
frame was classified as an animation-timing artifact and is not selected as
product evidence. The stable capture shows the real three-window geometry,
focused state, workspace rail and action surface.

The private release was staged again after this source tip from the same
audited Noctalia artifact. Its release identity is recorded by the staged
`release.json` and manifest; the previous `58c3ab89c7d4-4a39ceadd29b`
release remains the rollback. The active default beta prefix and the owner's
profile were not changed.

Persistent current evidence is under
`after-hours/previews/desktop-craft/<release-source-prefix>/`: everyday Guide
and launcher journeys, STUDIO at 931×511, Paper Displays/Settings, real dock
gallery, stable spatial overview, minimization and runtime measurements. The
six primary review categories are: dark desktop/applications, Paper desktop,
STUDIO draft/recovery, dock gallery, spatial overview and display controls.
All images use synthetic or explicitly authorized fixture content.

Quality classification at this checkpoint: Paper desktop, dock gallery and
spatial overview are Functional/Polished in isolated review; STUDIO,
minimization, display transactions and the detached lifecycle are Functional;
the optional minimization path remains Experimental for owner pointer
acceptance; the five appearances and overall artistic identity remain
unaccepted by owner review. Traditional title-bar buttons remain blocked by
the uninstalled, permission-gated Hyprbars dependency.

The final sampled nested stack used the real CLK_TCK with three six-second
windows per phase. Median runtime CPU was 0.167% of one logical core at idle,
occupied and fullscreen, and 0.333% with Overview open. Median runtime PSS
was 193817 KiB idle, 188908 KiB occupied, 193584 KiB Overview and 193856 KiB
fullscreen. These are isolated-compositor measurements, not gaming or GPU
benchmarks; no official-runtime comparison was possible because no official
Noctalia executable is available in PATH on this host.

## Desktop capabilities and release consolidation · current mission

The current working tree adds three scoped capabilities without replacing the
Noctalia architecture. System Atlas is an optional Functional widget backed by
the native monitor service; its compact, expanded, settings-persistence and
optional sensor paths are covered by the persistent review under
`after-hours/previews/desktop-capabilities-product-consolidation/`.

Traditional title controls remain Experimental. The pinned Hyprbars artifact
is built in the user-owned runtime-development tree and loaded only in the
verified nested compositor. The pointer fixture checks actual titlebar input,
maximize/restore, recoverable minimize/restore and close for identified
synthetic clients. The packaged `window-tools` service also owns the exact
maximize/restore and close dispatch used by the Lua bridge; no environment
variable from the Noctalia child is required by the compositor action.

The existing release manager remains the single install/update authority:
`scripts/after-hours.py install|update` stages an audited build, backs up the
stopped private profile and selects an immutable `current` release. Start and
restore stay explicit, and the official runtime, historical shell and
fallback release remain untouched. A deliberately invalid first staging
attempt supplied a ten-patch manifest to a fourteen-patch source revision and
was rejected by provenance checks. The corrected rerun used two compatible
fourteen-patch manifests and passed plan, install, locked-session protection,
update, preference preservation, rollback, restore and active-release removal
guards. The selected private release is
`3ec983cb94e8-c747770a9fe4`; the previous
`7f94dd3207b2-c747770a9fe4` remains available for rollback.

The staged payload's own launcher was exercised with the checkout fixtures:
System Atlas passed native load, compact/expanded rendering and persistence;
window-tools passed minimize/restore, restore-all, stale cleanup,
maximize/restore and exact close. The fixture code stayed outside the
distributable payload.

Quality classification: release manager Functional; System Atlas Functional;
Hyprbars controls Experimental. Owner physical interaction, daily visual
acceptance and personal-session Hyprbars approval remain open.

## Desktop preferences and modular widgets · 2026-12-15

This checkpoint verifies the audited Noctalia v5.6 release with patches
0001–0015, SHA-256
2d2a2266f2c4e2a2e09e3edb27f16210b38a09b596f3080a9a33f755e52439e1, against
the private nested compositor. The source revision at the start was f449f6a;
follow-up source and review-fixture changes are committed after this
checkpoint. The full Meson suite remains 207/207 from the matching release
build.

The compositor-preferences panel now has a completed pointer path in the
isolated compositor: open, toggle Draft, Apply the exact Hyprland option,
close, restart Noctalia, confirm persistence, restore the session baseline,
and verify removal of the profile override. Four full-resolution screenshots
are under after-hours/previews/desktop-preferences-modular-widgets/iteration-compositor-ui-final/.

System Atlas registration and native-picker selection passed for five
independent entries and the combined widget. The test scrolls to the actual
translated labels and completes the native widget editor without changing its
saved layout. GPU sampling was allowed to settle; this host returned real
usage, VRAM and temperature readings. The GPU module was refit to the
210×100 tile, and the combined widget now uses one native material and a
bounded detail summary. Removing an unsupported color setting from the
Paper calendar profile also eliminated its repeated native validation warning.
The fixture now fails if a plugin Luau error appears after a settings update;
this caught and drove a real regression fix during visual inspection.

The pinned Hyprbars plugin passed another real virtual-pointer run against
two synthetic windows using this release runtime. It validated hover,
owner-bound maximize/restore, recoverable minimize, and exact close while
the other client remained intact after a forced focus change. The optional
plugin is still not bundled into the normal release.

The release helper now writes the audit manifest beside the exact build
artifact consumed by the unified manager. The 15-patch candidate stages
without manually copying provenance. The previous installed release remains
the rollback target; the final source revision's install, status and rollback
fixture results are recorded below after the final audit/stage run.

Evidence is persistent under
$XDG_STATE_HOME/after-hours/previews/desktop-preferences-modular-widgets/.
All interaction tests used the nested Wayland/Hyprland session with isolated
IPC, D-Bus and XDG state. No personal session input or mutation was used.

Final release handoff: the source fix in 4d9ef60 makes archive contents
revision-aware, so older release revisions can be staged even when newer
helpers were not present at their commit. The manager fixture passed clean
install, update, active-session lock, favorite/widget preservation, Guide and
Overview pointer navigation, rollback, restore and release guards. A transient
null activePanelId and a click at the edge of Guide were test-fixture defects;
the fixture now waits safely and clicks the center of the control.

The private manager now selects 023892f1604f-2d2a2266f2c4, built from project
revision 023892f1604f27f80ebf74c5dedc1efbd745f87 and the 15-patch runtime
above. Release 9e93ee5ed794-c747770a9fe4 remains the previous rollback.
The selected session is stopped; no login activation was added. The exact
selected release and six reviewed captures are indexed under the commit
directory in the persistent preview tree.

## Minimized-window panel content fit · 2026-12-15

The final review caught that the optional minimized-window panel still declared
a fixed 360-logical-pixel height. With one entry this left a large empty area.
Noctalia v5.6 already supports `height = "content"` with a required `max_height`
for plugin panels, so no native patch or second layout service was needed. The
Window Tools panel now uses content height capped at 320 logical pixels; its
scroll view remains available for longer lists.

The isolated `minimize_review.py` passed against the selected 15-patch release
runtime after the plugin manifest change. It captured one- and two-window
states, checked exact restore, restore-all and stale-client cleanup. The single
window panel visibly contracts to its content. This review used synthetic
clients only. See the commit-specific evidence directory and the updated
roadmap entry. The runtime binary is unchanged. The unified manager staged and
selected project revision `d5ccfcc65932d2e675ba43bce02cfd4c55474da0`; release
`023892f1604f-2d2a2266f2c4` is its rollback target. The private profile remains
stopped and no autostart was added.

## Desktop experience and composition · 2026-12-15

This work began at project HEAD `f9e79044a6ee15f38632afad1755fb2f5bf1946e`.
It adds a Control Center route to reusable desktop-widget compositions and
extends the existing reversible compositor-preferences panel. The runtime
source and fifteen-patch native series did not change; the already audited
Noctalia v5.6.0 release artifact was reused without recompilation.

The five distributable appearances now provide six native Control Center
shortcuts: Wi-Fi, Bluetooth, notifications, audio, media and one After Hours
Tools route. Tools links to the existing widget editor, desktop compositions,
Displays, compositor preferences, STUDIO, Guide and native Settings. Native
Noctalia still owns its respective control and preference services.

Desktop compositions provides four built-in widget layouts and an eight-entry
private JSON library. The isolated UI run opened both routes with pointer
input, applied and undid a widget arrangement, preserved favorites and widget
settings/order, imported a valid normalized layout, rejected invalid clipboard
data, persisted the library across restart, and recovered a controlled
interrupted journal while preserving a later external edit. This verifies
conditional recovery; it does not claim atomic multi-key writes. The final
import capture waits for the UI frame and shows the imported one-widget Draft.
That review exposed a missing close-label translation, now fixed in English
and Spanish with a static key-coverage check.

Compositor preferences now include an adaptive/flat pointer-acceleration
selector and keyboard repeat rate/delay. Isolated pointer Apply changed the
actual Hyprland options, the values persisted across Noctalia restart, and
Reset returned to the session baseline. A helper fixture also checked typed
validation, stale apply rejection and preservation of an external compositor
edit.

Validation: `tests/validate.sh`, Python bytecode compilation, the typed helper
fixture, and both pointer-driven nested UI fixtures passed. Visual review used
Paper at 1366×768, scale 1, with the Noctalia v5.6.0 artifact carrying the
audited fifteen-patch series. No runtime rebuild or native-suite rerun was
needed because no C++ or patch source changed; the matching runtime suite is
historically 207/207. The isolated compositor logs include expected missing
host-service warnings for D-Bus/PipeWire and offline palette refresh; these
are environment limits, not claims about physical hardware controls.
A follow-up sampled the Noctalia process alone three times for six seconds per
state after a four-second warm-up (CLK_TCK=100): median CPU was 0.167% of one
logical core idle, 0.167% with the spatial overview open and 0% after closing;
median PSS was 152020, 154117 and 154030 KiB respectively. The post-close
footprint remains about 2 MiB above idle, which is not enough evidence to call
a leak. This short isolated sample is not a full-stack comparison or gaming
benchmark; raw values are retained with the review evidence.

The private profile was stopped before staging. The release manager selected
`6dd9be3c9aec-2d2a2266f2c4`, built from source commit
`6dd9be3c9aecf45fb5413347ec37cb9b51114b8a`; `d5ccfcc65932-2d2a2266f2c4`
remains the immediate rollback. Both release trees passed their full staged
file-manifest check and contain the same audited 15-patch Noctalia runtime
(`2d2a2266f2c4e2a2e09e3edb27f16210b38a09b596f3080a9a33f755e52439e1`). The
new profile backup was created by the unified manager. Status confirms the
private session is stopped.

Persistent evidence is indexed at
`after-hours/previews/desktop-experience-composition/6dd9be3/`; `latest` points
to this review. The evidence manifest records source revision, runtime digest,
Noctalia version and isolated 1366×768 Paper configuration. No personal
session received input or IPC; no autostart or administrative package changes
were made.

## Composition state regressions and full-stack sample · 2026-12-15

Commit `7f99f88bcb86d996eeb97f586a2dbe459a6e01d3` fixes two reproduced
composition-panel defects. Explicit `enabled=false` was lost through a Lua
truthiness idiom during preview, save and apply. A declarative input retained
its old edit buffer because its node key stayed constant after save. The
enabled-state and two-distinct-saves cases now pass in a pointer-driven nested
review, including Apply/Undo, library JSON, restart persistence and the
existing interrupted-journal/external-edit checks. Compact review at 931×511
also passed Control Center open/close, Tools, native widget-editor open/Escape,
and composition scrolling. Descriptive copy remains crowded at the low height.

The full-stack fixture was corrected to emit tab-separated output and sampled
three six-second windows per scene after two seconds settling, with real
`CLK_TCK=100` on a 16-logical-CPU host. It used the Noctalia v5.6.0 15-patch
release, two synthetic Wayland outputs, System Atlas composition and isolated
synthetic clients/services. Median Noctalia process CPU/PSS: System Atlas
0.667%/214085 KiB; Control Center 0.333%/221795 KiB; widgets hidden
0.167%/197374 KiB; occupied synthetic window 0.167%/196244 KiB; overview open
0.333%/198271 KiB; overview closed 0.167%/198231 KiB; fullscreen
0.167%/198195 KiB. Stack CPU varied from 0.167% to 4% of one core in the
occupied and overview-closed samples (their observed ranges were 1.167–3.833%
and 0.833–4%). Stack CPU/PSS medians by those same seven phases were
0.833%/391632 KiB, 0.5%/399342 KiB, 0.333%/374921 KiB, 3.667%/582276 KiB,
0.333%/584303 KiB, 3.5%/584271 KiB and 0.333%/599843 KiB. No per-process
attribution was collected. This does not support a gaming or performance
improvement claim. Raw values are in the commit-scoped persistent evidence
directory.

The unified manager staged `7f99f88bcb86-2d2a2266f2c4` from source commit
`7f99f88bcb86d996eeb97f586a2dbe459a6e01d3`, preserving
`6dd9be3c9aec-2d2a2266f2c4` as rollback. It reuses the audited release artifact
with the same 15 patches and executable digest; Noctalia was not rebuilt. The
pointer-driven composition transaction suite was repeated against this newly
selected release and passed. The private profile is stopped and no login
activation was added.

## Daily driver feature closure · 2026-12-15

This checkpoint started from `ff70187`; feature work is in `302e4c6e79153027bf53f6f543402fc6a4a5bdb6` and the validator correction is in
`75d28a21d533ff43c066bcd52269b28565a4b814`.

Desktop compositions now recognize Noctalia's native `media_player` and
`sysmon` widgets as roles. They compare the selected preset against available
widget types, show the missing role and route to the native editor, and
identify partial Apply. The manager still only changes position/visibility;
widget creation, widget settings, order and favorites remain owned by native
Noctalia. The schematic preview is labeled as such. Height is 476 logical
pixels; tests confirm essential controls can be reached at 931×511. Longer
copy remains dense at that size.

Desktop Tools shows the session's actual `AFTER_HOURS_NOCTALIA_MODE` value
without pretending that it can be changed live. It routes to the native System
and Clipboard panels and reports a failed IPC action. Compositor Preferences
adds tap-to-click, disable-while-typing and clickfinger booleans only when the
native snapshot reports a touchpad. The helper keeps these values within its
typed allowlist and conditional Apply/restore transaction. Fastfetch switched
its optional logo from a CachyOS-specific built-in to OS autodetection.

Validation against the selected staged release:

- `tests/validate.sh`; Python AST and plugin TOML/translation JSON/Fastfetch
  JSONC parsing; `git diff --check`; Fastfetch 2.72.0 config execution: PASS.
- `composition_native_roles_review.py`: pointer-driven draft, missing Clock
  notice, native editor open/Escape, partial Apply and Undo, preferences/order/
  favorites preserved: PASS.
- `desktop_tools_routes_review.py`: native System route, Escape, scroll,
  isolated synthetic clipboard item, native Clipboard route and Escape: PASS.
- `desktop_tools_review.py`: native route, save/apply/undo, two saves, valid
  and invalid import, restart persistence, interrupted transaction recovery
  and preservation of an external edit: PASS.
- `desktop_tools_compact_review.py`: tools, native editor and composition
  controls at 931×511 logical: PASS.
- Existing compositor preference state and pointer UI fixtures also passed
  earlier in this checkpoint; the touchpad itself was not physical hardware.

Runtime audit confirmed upstream `a5444b9a2c2bc7c1aed5c59298a268e45de14055`,
all 15 patch hashes, release settings, linked dependencies and executable SHA
`2d2a2266f2c4e2a2e09e3edb27f16210b38a09b596f3080a9a33f755e52439e1`. No C++
or patch source changed, so the 207/207 Meson suite is historical and was not
rerun. The release manager selected `75d28a21d533-2d2a2266f2c4`; previous
`302e4c6e7915-2d2a2266f2c4` is intact. The candidate is stopped, not enabled
at login, and the official runtime is unchanged.

Persistent synthetic evidence:
`after-hours/previews/daily-driver-feature-closure/75d28a2/`. Distribution
portability remains unverified outside CachyOS x86-64 / Hyprland 0.57.2;
Fastfetch is now less CachyOS-specific, but that is not full portability.
Physical touchpad behavior, owner acceptance and project-wide licensing remain
open.

### Daily composition completion and distribution checkpoint · 2026-12-15

The native widget path is now demonstrated end to end rather than only showing
the composition manager's missing-role notice. In a verified nested session,
the test opened Noctalia's editor, added the missing Clock and System Monitor,
confirmed that the draft did not write settings before **Done**, and verified
that the new widgets were added without changing existing widget settings,
the calendar, media-player preferences or dock favorites. It then applied
Ambient with an identified local synthetic MPRIS publisher, Everyday, and
System; all three captured actual visible widgets and persisted across a
runtime restart. The first test attempt selected the After Hours GPU entry
because the editor picker includes plugin widgets; the test was corrected to
navigate to the visible native System Monitor option and now checks the saved
type. This was a test-fixture navigation error, not a product-settings bug.

System Atlas was rerun on Paper at 1366×768. Its five picker entries, compact
and expanded composite, optional details, native settings changes and runtime
logs passed. The previous clipping observation was not reproduced in the
current release: full-resolution captures show the text and values within the
widget. Hyprbars' pinned experimental build also passed nested pointer tests
for owner-bound maximize/restore, minimize/recovery and close while a second
synthetic client remained focused. It remains optional, uninstalled and
excluded from the regular release.

The portability table now separates the tested same-host XDG stage from the
still-unverified clean Arch and other-distribution installs, and explains the
shared-library and x86_64_v4 fallback boundaries. The root project license
grant and asset redistribution review remain owner-level release blockers;
this checkpoint does not change those rights.

## Focused visual/runtime follow-up · 2026-12-16

Commit `72439abeb7a884d347de21fc6b1e1a88019f2ba9` refines the optional
System Atlas detail layout and expands the isolated Hyprbars compatibility
checks. System Atlas 0.3.0 now shows CPU temperature, storage and network in
separate aligned rows; storage usage and availability wording comes from the
English and Spanish catalogs. The combined widget and each module were loaded
in Noctalia's native editor, checked at 1366×768 and 931×511 logical sizes, and
exercised after live setting changes. No clipping or Luau errors appeared.
The visual treatment remains Functional and awaits owner acceptance.

The Hyprbars fixture verifies the plugin's documented per-application
`hyprbars:no_bar` rule against a synthetic GTK CSD window. The decoration
object remains attached but is hidden; the client top edge moved from y=96 to
y=64 and its height grew from 568 to 600, matching the released 32-pixel
reservation. No global rule was added. A separate fixture loads the pinned
plugin without Noctalia, creates a headless 1920×1080 output at scale 1.25
(1536×864 logical), and clicks its titlebar button with the guarded virtual
pointer. These tests use synthetic, identity-checked clients. Hyprbars remains
Experimental, optional and outside the normal release runtime. Full-session
fractional-scale behavior remains unvalidated because the Noctalia fixture
reloads its output configuration during startup; the plugin-only test does
not claim daily-session compatibility.

Validation: `tests/validate.sh`, Python fixture AST parsing and `git diff
--check` passed. The full nested System Atlas review passed on the newly staged
release. Hyprbars owner-bound maximize/restore, minimize/recover, exact close,
CSD exemption and fractional-scale button tests passed. No C++ patch or
runtime source changed, so the recorded Meson result remains the historical
207/207 result; executable SHA-256 is unchanged at
`2d2a2266f2c4e2a2e09e3edb27f16210b38a09b596f3080a9a33f755e52439e1`.

The private release manager selected `72439abeb7a8-2d2a2266f2c4` and retained
`eec05f9cbff8-2d2a2266f2c4` as `previous`; it backed up the stopped native
profile. The selected session remains stopped, the official Noctalia runtime
is unchanged, and no login activation was added. Persistent new evidence is at
`after-hours/previews/daily-driver-feature-closure/72439ab/`; `latest` points
to that directory. The captures are new synthetic evidence, not replacements
represented as the historic screenshots.
