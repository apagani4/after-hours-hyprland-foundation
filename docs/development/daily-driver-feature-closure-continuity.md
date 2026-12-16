# Daily Driver Feature Closure — Continuity

## Current checkpoint

- Branch: `experiment/foundation-noctalia`.
- Source checkpoint: `a55905d` (`fix: preserve caller environment across beta mode restarts`).
- Selected private release: `a55905d3f6fa-2d2a2266f2c4`.
- Previous release: `8c8292a63272-2d2a2266f2c4`.
- Runtime: Noctalia v5.6.0, upstream `a5444b9a2c2bc7c1aed5c59298a268e45de14055`, patches 0001–0015, executable SHA-256 `2d2a2266f2c4e2a2e09e3edb27f16210b38a09b596f3080a9a33f755e52439e1`.
- Private profile/session: stopped after release selection; no login activation.
- The selected release contains source revision `a55905d`; the staged release
  fixture exercises it only in nested Hyprland, and the personal beta remains
  stopped. The earlier lifecycle
  and composition evidence remains under
  `after-hours/previews/daily-driver-feature-closure/6d699d0/`; the newest
  application-integration evidence is under
  `after-hours/previews/daily-driver-feature-closure/2070eaa/` and `latest`
  points to the latter. The optional-controls configuration and regression
  tests are committed at `7abdb38`; `6d699d0` records its release-evidence
  checkpoint.

## Completed in the focused follow-up

- System Atlas 0.3.0 now presents optional temperature, storage and network
  details as separate aligned rows, and uses the English/Spanish catalogs for
  storage status wording.
- The real Noctalia widget editor and composite were exercised at 1366×768 and
  931×511 logical sizes. Picker labels, compact/expanded layouts, live settings
  and logs passed; no clipping or Luau runtime error was observed.
- Hyprbars' `hyprbars:no_bar` behavior was tested with an isolated GTK CSD
  window. The hidden decoration releases its 32-pixel reservation while the
  plugin object stays attached. No global rule was installed.
- The pinned optional Hyprbars binary was loaded in a separate headless nested
  compositor at scale 1.25. Its real virtual-pointer button dispatch passed.
- Release `72439ab...` was staged and selected privately, with the stopped
  profile backed up and the previous release retained.

## Daily-use closure recheck · 2026-12-16

- The Fish issue is a lifecycle distinction: `start` is detached and waits
  for readiness, whereas `start --foreground` intentionally remains attached
  for diagnostics. A nested PTY test reproduced terminal hangup stopping the
  legacy foreground path, then passed detached Fish launch, close/hangup
  survival, duplicate/update guards, manual restore, runtime-crash recovery,
  supervisor-crash recovery and a controlled setting surviving restore.
- Super-left/right tap, long press, Super chords, Escape/focus, temporary dock
  reveal/restore, overview actions, widget editor and per-output fullscreen
  behavior passed in the isolated review. The private release remains
  unchanged and stopped.
- Settings defaults to Basic only when no explicit preference exists. The
  native Advanced toggle is still available and persists across restart; the
  owner's stored preference was not reset.
- Displays is discoverable in both launcher search (`Arrange displays`) and
  the first visible portion of Desktop Tools. The panel test passed preview,
  keep/revert, stale/external-layout protection and watchdog recovery after
  Noctalia exit. The separate UI-route test opened native System and
  Clipboard, used Escape, and inserted only synthetic clipboard data.
- The native composition-completion journey was rerun on the selected release
  at 1366×768: Clock and System Monitor were added through the native editor
  and committed only with **Done**; Ambient, Everyday and System were applied
  with live widgets, existing settings and dock favorites preserved, and the
  final state survived a Noctalia restart. Ambient used a local synthetic
  MPRIS publisher. Captures are under
  `after-hours/previews/daily-driver-feature-closure/6d699d0/`.
- Optional Hyprbars controls were enlarged to 24 logical-pixel targets in a
  36-pixel titlebar. The nested regression fixture now checks tiled pointer
  controls, floating maximize/restore through the identity-scoped production
  service, true-fullscreen refusal, minimize/recovery, exact close, CSD
  exemption, plugin unload/reload and plugin-only 1.25-scale pointer input.
  Floating hit-testing was not claimed; an intermediate coordinate trial
  showed that its rendered decoration geometry did not match the observed
  pointer hit region. Hyprbars is not bundled or enabled in the ordinary
  release.

- A repeated, deliberately delayed nested click uncovered a maximize/restore
  race in the optional controls. The adapter now passes a press-time
  maximized-state token with the decoration owner's address/PID. Window Tools
  maps it to explicit set/unset dispatches after revalidating the target. The
  isolated pointer regression now changes focus during delayed restore and
  confirms the owner remains normal with its original tiled geometry. The
  fix is recorded in ADR 0075; keep Hyprbars Experimental pending physical
  owner acceptance.

## Validation boundaries

- Hyprbars remains Experimental, is not bundled or loaded by the normal beta,
  and has no physical-session acceptance.
- The reproduced delayed-restore focus race is covered and fixed in the
  optional adapter; ordinary beta window tools do not depend on Hyprbars.
- Composition completion is demonstrated on one 1366×768 virtual output;
  this rerun does not add a new empty-profile or multimonitor claim. Those
  cases remain covered only by the earlier isolated reviews recorded in the
  roadmap.
- The scale-1.25 button test is plugin-only. The full Noctalia test fixture
  reloads monitor configuration during startup and therefore does not yet
  retain its dynamically created fractional output.
- System Atlas remains Functional; visual acceptance belongs to the owner.
- Meson 207/207 is the previously recorded runtime suite result. No runtime
  C++ or patch source changed in this follow-up, so it was not rerun.
- Clean-install portability, a second distribution, full project license
  direction and public distribution rights remain open.

## Application integration and provenance follow-up · 2026-12-16

- Commit `2070eaa` adds a nested, bubblewrap-isolated real-application
  appearance review and corrects the old Guide coordinate in the terminal
  palette fixture. Firefox 162.0, Dolphin/Kate 26.08.3, Zenity 4.2.2, GTK
  3.24.52 and libadwaita 1.10.0 were the installed review versions.
- The process-scoped GTK 3 probe confirmed Adwaita dark at RGB 0.208 per
  channel. Zenity 4 received the same `GTK_THEME=Adwaita:dark` environment but
  remained light in the screenshot; it links GTK 4 and libadwaita. Dolphin
  and Kate kept their native Qt styling. Existing Kitty did not recolor after
  changing the scheme; newly launched Kitty and Alacritty used Paper light.
- The visual screenshots were checked at native 1366×768 under
  `after-hours/previews/daily-driver-feature-closure/2070eaa/`.
- The release manifest is tied to project revision `72439ab...`. A default
  preflight against the newer test checkout rejected the mismatch; an
  explicit plan for the exact audited revision passed. The existing private
  release was not restaged because this follow-up changes test fixtures and
  documentation only.
- The selected release remains stopped, with its previous release available
  as rollback. No physical input, fresh UWSM login, clean Arch install or
  public-rights clearance was established by this follow-up.
- No physical acceptance was performed. Hyprbars button hit-testing on
  floating clients and a full Noctalia fractional-scale output remain open.

## Behavior restart environment closure · 2026-12-16

- Commit `a55905d3f6fa636169bae8577301f1d96c87db9b` records the caller's XDG
  config/state/data/cache homes and data-search path in the private session
  recovery file before Noctalia receives its isolated XDG environment.
- The mode-restart worker validates that snapshot, restores it before calling
  the release manager, and refuses older/malformed active records for mode
  switching. Session recovery also uses the saved caller XDG values when it
  relaunches the prior shell's services. Wayland/runtime/compositor identity
  remains bound to the current session.
- A first fixture run caught that the staged release still represented the
  prior immutable commit; after reauditing the unchanged runtime artifact
  against `a55905d`, the staged UI test passed: select Ambient in Desktop
  Tools, Apply, wait for a new runtime identity, preserve favorites/icon size,
  then switch Gaming and Everyday, verify gaming dock reservation, rollback
  and restore. The fixture checks the caller XDG snapshot after start and each
  transition.
- Evidence: `after-hours/previews/daily-driver-feature-closure/xdg-recovery-a55905d/`.
  Screens show the mode selector open, its pending Ambient choice, Desktop
  Tools before application and synthetic desktop content. They are isolated
  review captures, not physical owner acceptance.
- The reaudited release is selected and stopped at
  `a55905d3f6fa-2d2a2266f2c4`; `8c8292a63272-2d2a2266f2c4` remains the staged
  previous release. The runtime binary and fifteen patches are unchanged, so
  the prior 207/207 native suite result remains applicable; the current
  validation adds repository checks and the staged nested pointer journey.
- No session services existed in the isolated review, so this run proves
  caller-environment round-trip and mode restart, not restoration of a live
  physical Quickshell/Waybar service set. Physical owner review remains open.

## Next useful work

1. Keep the optional titlebar plugin out of the default beta until its CSD
   policy and physical interaction are approved; do not claim floating
   pointer-hit validation.
2. Obtain owner feedback on System Atlas at ordinary viewing scale.
3. Continue the existing beta portability/install review; do not broaden
   compatibility claims based on same-host staging alone.

## Recovery

The private profile is stopped. `python3 scripts/after-hours.py status` reports
the selected and previous releases. To restore the previous release, run
`python3 scripts/after-hours.py rollback` from the checkout; to restore the
historical desktop after an active test session, use
`python3 scripts/after-hours.py restore`. Do not load Hyprbars in a personal
compositor.

## Optional titlebar maximize race closure · 2026-12-16

- Commit `f5ab285bf644f10bcfc8f82a4bbe468bb0cb116b` adds the pinned
  Hyprbars `{window_maximized}` press-time token. The first state-token test
  exposed an inverted mapping (`0` incorrectly dispatched restore); it was
  corrected so normal→maximized uses `set`, while maximized→restore uses
  `unset`. Window Tools still checks the exact address/PID and refuses true
  fullscreen.
- The rebuilt external plugin SHA-256 is
  `b9fd08b597e55aa2aa2a9c16e7c43341d2a90258bb02d242ca27ef0ae91849ff`.
  Its patch exactly matches the local pinned-source diff and applies cleanly
  to an archive of Hyprbars `2e03a09a92ba8b0adcd2840a69d84ffc2174b886`.
- Post-commit isolated fixtures passed: delayed pointer restore while focus
  changes; tiled and floating maximize/restore; fullscreen refusal;
  minimize/recovery; exact close; unload/reload; plugin-only scale 1.25; and
  the broader Window Tools minimize, panel, restore-all and stale-client test.
- Captures and the test manifest are under
  `after-hours/previews/daily-driver-feature-closure/f5ab285/`. The private
  Noctalia release remains stopped and unchanged. Hyprbars remains
  Experimental, not packaged or loaded by the regular beta; no physical
  session interaction or owner acceptance is claimed.
