# Roadmap

## Phase 01 — architecture and visual exploration

- [x] Compare Quickshell, AGS/Astal, Waybar and Eww availability and tradeoffs.
- [x] Execute an isolated QtQuick prototype and keep Waybar as fallback.
- [x] Capture three visual directions without changing the active shell.
- [x] Establish centralized prototype tokens and measure local client cost.
- [x] Port the selected study to the installed Quickshell package in an
      isolated native shell.

## Phase 02 — native shell and first functional release

- [x] Verify official Quickshell installation and available modules.
- [x] Implement the isolated multi-monitor Quickshell shell.
- [x] Bind workspaces, PipeWire, networking, MPRIS, desktop entries and the
      existing notification service.
- [x] Keep Waybar as a switchable fallback and measure both clients.
- [x] Audit distributable files and prepare the local GitHub preflight.
- [ ] Resolve the local Quickshell/Qt package alignment warning.
- [ ] Add session-level autostart only after explicit user approval.
- [ ] Perform microphone, screen-sharing, lock/unlock and fullscreen-VRR tests.
- [x] Review the native composition critically before extending it.

## Phase 03 — composition and identity

- [x] Read the owner-provided artistic direction and preserve its distinctions
      between confirmed preferences, prior decisions and hypotheses.
- [x] Preserve a local rollback reference to the Phase 02 shell.
- [x] Build three executable, structurally different composition studies.
- [x] Select the editorial ledger study for the current implementation.
- [x] Make the launcher and control center appear on the focused monitor only.
- [x] Remove duplicate per-monitor clock timers and use one shell clock pulse.
- [x] Capture the real desktop, windows, launcher and control center without
      blur or decorative animation.
- [x] Repeat the Quickshell/Waybar resource comparison with a longer sample.
- [ ] Confirm the visual direction with the owner before treating it as final.

## Phase 04 — desktop as a whole (historical)

- [x] Review the Ledger hypothesis against live layout and captures.
- [x] Reserve panel space correctly on both monitors.
- [x] Recompose the bar, launcher and control room as an editorial desktop
      rather than independent repeated widgets.
- [x] Integrate scoped Kitty and SwayNC profiles without changing global
      desktop themes.
- [x] Add portable desktop-profile installation and rollback.
- [x] Compare Quickshell and Waybar under a repeatable local protocol.
- [x] Capture clean real desktop states at full monitor resolution.
- [ ] Resolve official Quickshell/Qt package alignment before production use.
- [ ] Confirm the visual direction with the owner before making it permanent.
- [ ] Validate real game fullscreen/VRR, microphone, lock/unlock and portal
      sharing interactively.

## Phase 05 — artistic recomposition (current hypothesis)

- [x] Review Ledger critically against real captures and preserve it in Git as
      a rollback reference.
- [x] Implement the compact Nocturne Field shell with focused-monitor actions.
- [x] Add original complementary procedural backgrounds with clear provenance.
- [x] Replace repeated branding and redundant permanent labels.
- [x] Add real desktop-entry icons and keyboard selection to the launcher.
- [x] Add real output/microphone mute, PipeWire volume, notification, audio
      device and lock-session actions to Mix.
- [x] Validate empty, windowed, launcher, control, notification and alternate
      background captures on the live session.
- [x] Repeat Quickshell/Waybar measurements and record global-metric limits.
- [ ] Confirm the direction with the owner before treating it as final.
- [ ] Add robust input automation for launcher text and slider interaction.
- [ ] Resolve the official Quickshell/Qt package alignment before production.

## Phase 06 — refinement and character (current hypothesis)

- [x] Compare a graphic Nocturne Litho study with a material Pigment Room
      study using the same monitor framing.
- [x] Select and install the original Pigment Room pair as offline-rendered
      backgrounds, keeping both SVG sources and a reversible alternative.
- [x] Reduce permanent diagnostic labels and give the compact bar a clearer
      typographic scale and icon-led actions.
- [x] Rank real desktop entries by name, generic name and keyword, with icon
      fallback and one-shot asynchronous index refresh.
- [x] Reorganize MIX around real PipeWire controls, context and session action
      hierarchy.
- [x] Add a single JSON preference surface shared by shell and wallpaper
      helper, with an explicit override path for installed users.
- [x] Capture and inspect empty, application, launcher, MIX, notification and
      no-effects states on both monitors.
- [x] Measure fresh idle CPU/RSS and repeated overlay cycles; document GPU and
      VRAM attribution limits.
- [ ] Confirm the direction with the owner before treating it as final.
- [ ] Resolve the official Quickshell/Qt package alignment before production.
- [ ] Add robust input automation for launcher text and slider interaction.

## Phase 07 — personalization studio

- [x] Move live preferences outside the repository into an XDG config file.
- [x] Add schema version 2 normalization and migration from the Phase 06 flat
      preference shape.
- [x] Add atomic persistence, invalid-file recovery, defaults and bounded
      values without an arbitrary command field.
- [x] Add a focused QML Personalization Studio with staged Apply/Cancel.
- [x] Expose palette, accent, surface opacity, density, motion, bar position,
      component visibility and complementary backgrounds.
- [x] Add local image selection and keep local paths out of portable exports.
- [x] Add validated profile import/export and restore defaults.
- [x] Keep Waybar and the existing installer/rollback path available.
- [ ] Validate the Studio on a clean Arch/CachyOS installation.
- [ ] Add automated keyboard/input coverage when a portable test utility is
      selected through a separate dependency decision.

## Phase 08 — design language and desktop experience

- [x] Preserve Phase 07 as a local tag `phase-07-reference`.
- [x] Add permanent product-ambition principles to `AGENTS.md` while keeping
      the artistic direction as the transversal reference.
- [x] Compare the reference project's integration model with the current
      Quickshell 0.3.2 APIs and official lifecycle guidance.
- [x] Introduce a reusable control library with custom construction and native
      keyboard/focus behavior.
- [x] Add an executable component gallery for visual and interaction review.
- [x] Add the demand-loaded ATLAS overview using real workspaces and windows.
- [x] Add a conditional SystemTray integration without placeholder states.
- [x] Reuse the control language in INDEX, MIX and STUDIO where appropriate.
- [ ] Add richer notification, clipboard and capture surfaces after separate
      service and privacy decisions.
- [ ] Design a real screen-share picker and window thumbnails only after a
      portal/screencopy decision with explicit lifecycle and privacy tests.
- [ ] Validate the expanded shell on a clean Arch/CachyOS installation.
- [ ] Resolve the official Quickshell/Qt package alignment before production.

## Phase 09 — living desktop and spatial interaction

- [x] Preserve Phase 08 as the local `phase-08-reference` tag.
- [x] Compare metadata geometry, optional in-memory screencopy and live
      thumbnails before implementing Atlas previews.
- [x] Map real toplevel geometry to a per-monitor Atlas board.
- [x] Add keyboard activation, search and guarded workspace-drop dispatch.
- [x] Keep preview capture opt-in, memory-only and absent when Atlas is closed.
- [x] Add a bottom-layer contextual field for empty workspaces without an
      exclusive zone or permanent input interception.
- [x] Integrate contextual desktop and Atlas preview choices into schema 3
      preferences and Personalization Studio.
- [x] Validate real controlled windows, workspace movement, preview capture,
      two monitors, alternative background and reduced-motion behaviour.
- [x] Measure fresh process CPU/RSS for idle, Atlas-open and post-close states
      over 20-second intervals, plus repeated Atlas cycles.
- [ ] Add robust portable keyboard/pointer automation for human-like input
      coverage after a separate dependency decision.
- [ ] Validate portal-mediated capture and screen sharing before adding any
      capture picker or live-preview mode.
- [ ] Resolve the official Quickshell/Qt package alignment before production.
- [ ] Confirm the contextual composition and Atlas representation with the
      owner before treating either as final.

## Phase 10 — sound and atmosphere

- [x] Compare native Quickshell MPRIS/PipeWire, CAVA and custom-analysis paths.
- [x] Add real MPRIS Listening Room controls with capability-gated actions.
- [x] Add surface-scoped native PipeWire peak response with reduced-motion
      and visual-language preferences.
- [x] Recompose MIX around output/input controls and an honest pavucontrol
      boundary for per-application routing.
- [x] Integrate real playing/paused media context into LivingField.
- [x] Extend Atmosphere with paired previews, material notes and palette
      studies without automatic song-driven identity changes.
- [x] Validate with controlled real MPRIS playback, pause/play/seek and output
      peak data; restore the test state afterwards.
- [x] Measure closed, analyzed and analysis-disabled surface states and record
      the native monitor cost.
- [ ] Rebuild/align the official Quickshell package with the installed Qt
      runtime before production stability claims.
- [ ] Evaluate CAVA or another spectral source only with a measured lifecycle
      and an explicit privacy decision.
- [ ] Confirm the musical direction and visualizer language with the owner.

## Phase 11 — everyday instruments and desktop integration

- [x] Add a native, event-driven OSD for output/microphone/attention state.
- [x] Keep SwayNC as the sole notification server and expose aggregate state
      without copying notification content into shell state.
- [x] Add capability-gated capture, OCR and optional annotation commands.
- [x] Add an opt-in cliphist adapter with no-retention fallback behaviour.
- [x] Add the Everyday surface and integrate it with preferences schema 5.
- [x] Reduce Atlas secondary rail weight and improve preview legibility.
- [x] Replace LivingField decorative slogans with contextual workspace state.
- [x] Document the existing Qt/Quickshell mismatch and a reproducible,
      owner-authorized official-package rebuild path.
- [x] Validate syntax, repository hygiene, live reload, OSD response and
      preference/attention restoration.
- [ ] Resolve the Qt package alignment before making production stability
      claims.
- [ ] Validate the owner-owned screenshot shortcut conflict and install the
      portable Phase 11 bindings only after that manual decision.
- [ ] Add portal-mediated capture and a tested annotation backend when a
      suitable package is explicitly selected.

## Phase 12 — system experience and reliability

- [x] Compare Hyprlock, Quickshell WlSessionLock, Hypridle and UWSM/systemd
      ownership before selecting the session architecture.
- [x] Add an art-directed, real Hyprlock configuration without screenshot
      leakage or custom password handling.
- [x] Add bounded schema 6 session preferences and atomic Hypridle rendering.
- [x] Add an opt-in `SESSION` surface with real lock and double-confirmed
      disruptive actions; do not execute disruptive actions during validation.
- [x] Add optional systemd user units attached to `graphical-session.target`
      without enabling them or affecting GNOME/Plasma.
- [x] Inspect the pinned Arch Quickshell PKGBUILD and the open CachyOS rebuild
      request; document an owner-authorized, reproducible procedure.
- [x] Validate Hypridle's generated configuration in the live Wayland session,
      QML reload, monitors and no duplicate services.
- [ ] Owner performs the first real lock/unlock test in person.
- [ ] Resolve the Qt build/runtime mismatch before production stability claims.
- [ ] Decide whether to enable the optional systemd units after rollback and
      duplicate-instance testing.

## Phase 13 — application integration and desktop cohesion

- [x] Audit the installed GTK, libadwaita, Qt, Kitty, file manager, browser,
      icon, cursor and font boundaries.
- [x] Compare global settings, per-application configuration, wrappers and
      UWSM session-scoped environment; select the smallest reversible bridge.
- [x] Add schema 7 `integration.applicationTheme` with migration and staged
      STUDIO controls.
- [x] Generate a Hyprland-only UWSM appearance profile with validation,
      dry-run, atomic writes and rollback.
- [x] Generate a palette-aware Kitty fragment through a native include.
- [x] Preserve GNOME/KDE settings and leave Qt platform themes native.
- [x] Validate installation simulation, isolated apply/rollback, syntax and
      live shell reload.
- [ ] Resolve the official Quickshell/Qt package alignment before production.
- [ ] Compare GTK/libadwaita and Qt applications after a fresh owner-reviewed
      Hyprland login.
- [ ] Decide whether licensed icon/cursor resources justify a separate phase.

## Noctalia foundation — runtime and live validation

- [x] Recover and verify the official CachyOS Noctalia 5.6.0-2.1 package
      without administrative installation.
- [x] Persist the approved extracted runtime outside the repository and
      validate its auxiliary resource tree at launch.
- [x] Execute the isolated session with duplicate-instance prevention and
      explicit restoration.
- [x] Validate the local plugin manifest, real MPRIS states, artwork, compact
      and expanded layouts, and the appearance picker surface.
- [x] Validate a synthetic fullscreen transition and record the absence of
      physical input tooling without claiming pointer acceptance.
- [ ] Perform owner-presence pointer acceptance for the picker and a real
      daily-player test.
- [ ] Repeat controlled long-window memory measurements before daily-use or
      gaming claims.

## Product & Experience Rethink — current direction

- [x] Preserve a reversible starting tag at `b2a946c` before changing the
      product direction.
- [x] Compare mature shells and desktop environments for discoverability,
      running-application access, settings, workspaces and distribution.
- [x] Reframe the next unit of work from isolated panels to complete user
      journeys.
- [x] Add a real running-window ribbon to the existing bar.
- [x] Add a focused-monitor field guide with real daily actions.
- [x] Add familiar baseline shortcuts for close, switch, search, fullscreen,
      Atlas and help without changing the login method.
- [x] Add an idempotent fixed action bridge with an active-process path and a
      portable installed-shell fallback.
- [x] Add a per-monitor application shelf that remains useful on an empty
      workspace, resolves portable desktop-entry favorites and exposes real
      open windows.
- [x] Add guarded context actions for focus, graceful close, float/fullscreen,
      workspace move and monitor move.
- [x] Add direct empty-field actions and schema-8/STUDIO controls for shelf
      visibility, auto-hide, open windows and validated favorites.
- [x] Add schema-11 dock modes: persistent measured reservation, floating,
      auto-hide and smart single-window behaviour, with staged Studio control.
- [x] Extend INDEX to search applications, deliberate live-window queries and
      real shell actions without exposing window titles in the initial list.
- [x] Make favorite pinning/reordering direct from the dock and keep open
      application groups discoverable across workspaces and monitors.
- [x] Resolve live Atlas application identity through the shared app-id path and
      reuse application icons in its geometry cards.
- [x] Verify the optional Quickshell service restores backgrounds before launch
      without requiring the unit to be enabled.
- [ ] Complete an owner-led first-use pass with keyboard and pointer input.
- [ ] Decide whether the shelf should evolve into previews or drag interactions
      after the owner walkthrough; do not add minimisation that Hyprland does
      not provide.
- [x] Rework INDEX around the application/window/action journey without adding
      another daemon or parallel settings system.
- [ ] Rework MIX and STUDIO around complete journeys rather than adding another
      independent panel for each capability.
- [ ] Validate a gaming/multi-monitor profile with controlled fullscreen,
      notification, VRR and recovery tests before making performance claims.
- [ ] Resolve the official Quickshell/Qt package alignment before production
      stability claims.
- [ ] Use owner visual review as a release gate for the next art direction.

## Desktop quality reset — current gate

- [x] Preserve a reversible starting tag at `8032c01` before the visual reset.
- [x] Reproduce the reviewed orbital composition and diagnose the black
      background and missing application icons from live evidence.
- [x] Add a shared application-icon resolver using the installed Quickshell
      and FreeDesktop paths; remove the `source.length` false-negative path.
- [x] Redesign FieldBar around real workspaces, focused context, explicit
      actions and legible hierarchy.
- [x] Redesign ApplicationDeck as a content-sized, icon-bearing application
      and window shelf with live workspace destinations.
- [x] Reserve the dock's bottom working area so tiled windows are not obscured.
- [x] Compare wallpaper-plus-bar+dock, editorial canvas and historical orbit
      compositions using real full-resolution captures.
- [x] Make the canvas studies opt-in in the distributable and current personal
      defaults while retaining migration and STUDIO controls.
- [ ] Owner accepts or rejects the selected direction after pointer and
      keyboard use; no visual direction is marked final by this mission.
- [x] Refine INDEX, context menus and dock grouping with real synthetic windows,
      dynamic workspace/monitor targets and full-resolution inspection.
- [ ] Obtain owner-led keyboard/pointer acceptance before promoting these
      components from Polished-for-review to Accepted.
- [ ] Resolve the Qt build/runtime alignment before production claims.

## Community research and product evolution — current experiment

- [x] Preserve a reversible starting tag at `57d8918` before the spatial
      composition experiment.
- [x] Compare community shells and desktop projects for spatial widgets,
      discoverable actions, declarative layouts and distribution boundaries.
- [x] Add an optional `LivingCanvas` bottom layer with real DesktopEntry
      launches and direct empty-workspace actions.
- [x] Compare two structurally different canvas studies: orbit and editorial.
- [x] Add an inline, capability-gated MPRIS instrument without a new daemon or
      permanent audio-analysis cost.
- [x] Expose the canvas choice through schema 11 and the existing STUDIO Apply,
      Cancel, Reset and profile pathways.
- [ ] Complete the owner's pointer-led review of both compositions.
- [ ] Decide whether a constrained editor with normalized positions is worth
      the added complexity; do not persist pixel coordinates yet.
- [ ] Revisit ApplicationDeck grouping and direct manipulation only after the
      canvas and shelf are evaluated as one user journey.
- [ ] Validate the new layer with controlled fullscreen, hotplug and gaming
      scenarios before making performance claims.

The validation method for this direction is: prototype a complete journey,
test real state and keyboard/pointer interaction, inspect full-resolution
captures, measure closed/open lifecycle cost, obtain owner feedback, and only
then promote the implementation into the main shell.

## Visual craftsmanship — current review gate

- [x] Compare three structurally different visual studies: Night Press,
      Atelier and Signal, using the same environmental image and synthetic
      content.
- [x] Promote Night Press provisionally to the live bar and application shelf
      without changing the compositor, services or preference architecture.
- [x] Make the bar responsive so action density and workspace indexing adapt to
      narrower screens without overlap or workspace-number overflow.
- [x] Refine the dock material, hierarchy, icon scale and content sizing while
      retaining real window groups and context actions.
- [x] Increase INDEX's usable result area and inspect its first frame at full
      resolution.
- [ ] Obtain owner approval of the selected visual direction; the studies are
      not an accepted final identity.
- [ ] Revisit the empty workspace as a separate visual decision after the bar,
      dock and launcher have passed an owner-led daily-use review.

The current live direction is classified as **Functional / Polished for
review**. The isolated studies are **Experimental** and contain synthetic
content; they do not prove shell interaction.

## Reconstruction gate — current

- [x] Preserve `d2a7b37` and create an isolated experimental worktree.
- [x] Compare three structurally different complete desktop compositions:
      Lumen, Orrery and Margin.
- [x] Verify the study icon resolver with recognizable application icons.
- [x] Capture empty, applications, launcher and controls scenarios for each
      proposal at full desktop resolution.
- [ ] Obtain the owner's visual selection; do not promote a proposal without
      approval.
- [ ] Convert the selected composition into real Hyprland-backed surfaces,
      retaining existing services and preferences.
- [ ] Validate keyboard and pointer journeys with real applications.
- [ ] Re-measure lifecycle cost before any default promotion.

## Reconstruction next generation — current

- [x] Preserve the previous shell and isolate a new Quickshell worktree.
- [x] Compare own reconstruction against mature ecosystem patterns without
      copying code or assets.
- [x] Connect a new visual composition to live DesktopEntries, Hyprland,
      MPRIS and PipeWire models.
- [x] Refine the first visual pass after inspecting full-resolution captures.
- [x] Replace provisional favorites with a read-only adapter over the portable
      Preferences model; keep Apply/Cancel ownership in the existing shell.
- [x] Implement one per-monitor Top surface with an explicit persistent-region
      input mask and modal OnDemand focus, avoiding duplicate full-screen QML
      instances.
- [x] Keep Hyprpaper as the default wallpaper owner and make QML art opt-in.
- [ ] Complete non-blocking input policy and owner-led keyboard/pointer review.
- [ ] Add deeper window actions only after the composition passes daily-use
      review.
- [x] Measure fresh/idle and repeated launcher/empty lifecycle cost; memory
      stabilizes, while CPU remains a known optimization issue.
- [ ] Resolve Qt package/runtime alignment before any promotion.
- [ ] Obtain explicit owner approval before changing the default shell.

These studies are a decision gate, not a new default. Their synthetic state
must not be described as implemented functionality.

## Strategic foundation reassessment — experimental

- [x] Preserve the Quickshell generations and Night Assembly as recovery.
- [x] Inspect a current native Wayland shell and compare configuration,
      derivation and component-reuse strategies.
- [x] Create a reversible Noctalia worktree without installing or enabling it.
- [x] Add a one-way schema-11 preference adapter and an original custom palette.
- [x] Validate the generated TOML with the available CachyOS Noctalia package.
- [x] Obtain authorization for an isolated Noctalia-only live session.
- [x] Capture and measure bar, dock, launcher, control center and widgets.
- [x] Compare visual quality and lifecycle cost against the old Quickshell
      shell before considering any migration.
- [ ] Decide whether Noctalia configuration is sufficient or a documented
      derivative/plugin boundary is justified.

The graphical study remains disposable and does not promote Noctalia to the
default shell. Its native Settings and widget editor are authoritative only
inside the temporary XDG tree; the portable After Hours adapter remains a
one-way seed. The study is `Functional / Experimental`: owner-led pointer and
keyboard acceptance, a clean two-monitor privacy-safe review, and a final
decision about migration remain open.

The Noctalia worktree is an experimental foundation, not a new default. It
must not run beside SwayNC, the existing tray host or the After Hours
Quickshell process.

## Noctalia foundation consolidation — current

- [x] Add a persistent, isolated launcher with runtime/version validation,
      locking, backups, native-settings preservation and one-command recovery.
- [x] Make ownership explicit for the temporary notification daemon,
      wallpaper, SwayNC and the historical shell; restore only what was
      detected before launch.
- [x] Add the original, lazy `after-hours/ambient-instrument` desktop widget
      using Noctalia's native MPRIS model and local artwork only.
- [x] Place one widget instance per detected output without encoding monitor
      names or geometry in the distributable configuration.
- [x] Validate Paper and Atelier live with the extracted CachyOS 5.6 runtime,
      including safe captures of the desktop, launcher, audio controls,
      Settings and widget editor.
- [x] Validate native export, seed-theme backup/switch and descriptor-lock
      release during shell recovery.
- [ ] Complete owner-led keyboard/pointer acceptance and a real MPRIS player
      test; IPC openings are not human acceptance.
- [ ] Review fullscreen/hotplug and broader service ownership before any
      promotion beyond the experimental branch.
- [ ] Define the long-term relationship between portable STUDIO profiles and
      Noctalia-native Settings without introducing two active writers.

This foundation is **Functional / Experimental**. It is not a new default and
does not resolve the historical Qt/Quickshell build-runtime mismatch.

## Noctalia creative development — current

- [x] Add three structurally different native Noctalia compositions: Atelier,
      Tidal and Paper.
- [x] Add original procedural SVG background pairs and custom palettes without
      external image dependencies.
- [x] Run each composition in a disposable XDG profile on the real Wayland
      session and review full-resolution captures.
- [x] Exercise native launcher, Settings, widget editor and audio controls.
- [x] Keep native Noctalia settings authoritative inside the creative preview;
      retain the JSON adapter as a separate import path.
- [x] Disable plugin execution and automatic updates for the study, and record
      the remaining palette-catalog initialization behavior.
- [x] Compare indicative 20-second RSS, PSS and CPU samples with the restored
      Quickshell stack, including auxiliary processes.
- [ ] Complete owner-led keyboard/pointer acceptance and fullscreen review.
- [ ] Decide whether Paper, another composition or a new direction merits a
      deeper Noctalia adaptation; do not promote automatically.
- [ ] Define a public relationship between native Noctalia settings, portable
      After Hours profiles and future STUDIO integration.

The three compositions are **Functional / Experimental**. Paper is the
provisional visual lead, not an accepted identity or a new default.

## Noctalia art and extensions — current

- [x] Add an isolated Observatory composition with a structurally different,
      public-domain photographic background.
- [x] Hide empty/idle bar media state instead of presenting a permanent
      “Nothing Playing” affordance.
- [x] Evolve `ambient-instrument` with real local MPRIS artwork, metadata,
      progress, duration and transport controls.
- [x] Keep plugin execution local, lazy and free of a second media daemon or
      remote artwork downloader.
- [x] Record source rights and asset modifications in sidecar documentation.
- [x] Run and inspect the new profile on the real session, including a safe
      synthetic MPRIS demonstration and shell restoration.
- [ ] Complete owner-led keyboard/pointer, fullscreen and hotplug acceptance.
- [ ] Decide whether the art direction is ready for a deeper Noctalia theme
      adaptation; no visual identity is accepted by this phase.

## Noctalia daily desktop — current

- [x] Add one-time registration of an explicitly approved Noctalia 5.6
      runtime, with private state and stale-path failure.
- [x] Add a narrow in-session appearance picker that preserves native layout,
      favorites and widgets.
- [x] Add compact/expanded modes to `ambient-instrument` without a second
      media service or remote artwork fetcher.
- [ ] Re-run the isolated session with the approved runtime and exercise the
      picker with pointer input.
- [ ] Exercise the compact widget against an installed local MPRIS player.
- [ ] Validate fullscreen, second-monitor interaction and recovery in a real
      Noctalia session.
- [ ] Decide whether the appearance picker should remain plugin-owned or be
      folded into a future portable After Hours profile layer.

Observatory and the original media widget are **Functional / Experimental**;
they are not a new default.

## Runtime consolidation and spatial workspace experience — current

- [x] Reconcile the complete runtime provenance against upstream v5.6.0 and
      the seven After Hours patches; no later runtime patch was found.
- [x] Replace vanished temporary JSON/STB development inputs with a persistent
      user-owned dependency prefix and document its fingerprints.
- [x] Recover nested Hyprland command IPC by waiting for the lazy command
      socket after a child-scoped read-only monitor probe.
- [x] Keep nested D-Bus/configuration state private and verify the exact child
      Wayland/Hyprland identity before actions.
- [x] Add a first real `spatial_overview` panel using live monitors,
      workspaces, clients and identity-checked focus/close actions.
- [x] Build and register the complete seven-patch release variant with a
      persistent dependency prefix and verify it in the nested compositor.
- [x] Preserve real overview, Guide and synthetic-client evidence under the
      persistent preview tree, including CPU/RSS/PSS samples.
- [ ] Visually refine the overview after fresh full-resolution captures and
      owner-presence pointer/keyboard review.
- [ ] Add actual spatial tile placement only if the grouped live representation
      is insufficient and a localized runtime layout extension is justified.
- [ ] Validate multiple outputs, fullscreen, client disappearance and capture
      budget in the isolated compositor without claiming gaming benchmarks.

The consolidated runtime and overview are **Functional / Experimental**. The
official CachyOS runtime and the historical shell remain recovery paths; this
phase does not enable autostart or promote a visual identity.

## Noctalia desktop experience — current

- [x] Correct the persistent profile mismatch that could create a second bar
      while switching the isolated seed theme.
- [x] Use fully-qualified Noctalia plugin widget IDs in every profile and
      verify the real runtime no longer reports the palette widget as unknown.
- [x] Refine Observatory's floating bar, idle media visibility and readable
      MPRIS composition without changing the historical shell.
- [x] Make the appearance picker bounded, preview-led and rollback-aware while
      keeping native Noctalia Settings authoritative for layout and widgets.
- [x] Exercise the real panel, Paper/Observatory application, MPRIS fixture,
      tiled demonstration windows and simultaneous synthetic fullscreen.
- [x] Add an idle-friendly second-tick policy and repository checks for the
      plugin/runtime contract.
- [ ] Complete physical pointer/keyboard acceptance with the owner.
- [ ] Validate with a daily local MPRIS player and decide the final fullscreen
      dock policy before any daily-use promotion.

This remains **Functional / Experimental**. The visual direction is not
accepted, Noctalia is not enabled at login, and the historical Qt/Quickshell
compatibility issue remains open.

## Foundation — current

- [x] Audit the running compositor, session manager, portals, audio and GPU.
- [x] Make monitor modes, layout, workspace policy and VRR policy explicit.
- [x] Create reversible host backup and record limitations.
- [x] Establish repository rules, structure, installer design and ADRs.
- [x] Smoke-test Wayland screenshot and clipboard paths.
- [x] Create a minimal Waybar prototype without making it the final UI.

## Architecture prototype — historical checklist

- [x] Install and document Quickshell's dependency delta.
- [x] Build equivalent clock/workspace/audio/network surfaces on Quickshell
      and Waybar.
- [x] Measure idle behavior with a repeatable protocol.
- [x] Record the Phase 02 implementation decision.

## System foundation

- [ ] Add robust user-configurable keyboard and pointer profiles.
- [ ] Add clipboard history only with an explicit dependency decision.
- [ ] Validate lock/idle, microphone, portal screen sharing and fullscreen VRR
      interactively.
- [ ] Add tests for installer simulation, backups, config validation and
      secret/path scanning.

## Product layers

- [ ] Build the original shell visual system and palette tokens.
- [ ] Add launcher, control center, media, notifications and monitoring.
- [ ] Add optional gaming mode and per-monitor backgrounds.
- [ ] Add accessibility settings and hardware adaptation UI.
- [ ] Package, document and test on clean Arch and CachyOS installations.

## Noctalia visual deepening — current

- [x] Replace the repeated capsule treatment in Observatory and Paper with a
      continuous, readable bar composition and verify the profile on the live
      runtime.
- [x] Refine the dock's proportions, icon scale and material while keeping
      real application entries and per-output ownership.
- [x] Redesign `ambient-instrument` compact and expanded layouts as distinct
      compositions, using local original artwork and lower idle update cost.
- [x] Evolve STUDIO into a composable personalization surface with real
      palette, wallpaper and bounded bar/dock arrangement actions, persistent
      previews, explicit scope and rollback messaging.
- [ ] Add user-owned composition export/import without creating a second
      persistence authority alongside native Noctalia Settings.
- [x] Validate normal tiled windows, one-monitor fullscreen, simultaneous
      fullscreen, the non-occupied monitor and exact temporary Hyprland
      appearance restoration using synthetic demonstration windows.
- [x] Repeat CPU/RSS/PSS samples with and without the local MPRIS fixture using
      the actual CLK_TCK and logical CPU count.
- [ ] Complete owner-presence pointer/keyboard acceptance and a daily local
      MPRIS-player run; IPC and synthetic windows are not human acceptance.
- [ ] Decide with the owner whether the visual direction is sufficiently
      polished for promotion; it remains Functional / Experimental.
- [ ] Resolve the historical Qt/Quickshell package alignment before any
      production stability claim.

The bar, dock, ambient widget and STUDIO changes are a reversible visual
deepening of the Noctalia foundation. The composition previews are explicitly
synthetic. No new default shell, login autostart or persistent compositor
appearance change was introduced.

## Noctalia flagship composition — current

- [x] Select Observatory provisionally as the strongest complete composition
      and refine its empty, tiled-window and multimedia states on the live
      5.6 runtime.
- [x] Remove the global active-window title from the per-monitor group after
      observing its duplicated title in a two-output capture.
- [x] Add one readable generated calendar and retain the real ambient widget
      as the only media scene; avoid duplicating a clock or the dock's
      application identities on the desktop.
- [x] Apply an optional, reversible Hyprland window treatment and restore
      border gradients, rounding and shadows exactly after the test session.
- [x] Exercise STUDIO, MPRIS track/pause transitions, tiled synthetic windows,
      one-monitor fullscreen and simultaneous fullscreen without claiming
      physical pointer/keyboard acceptance.
- [x] Measure the live Noctalia process with and without visible media using
      real `CLK_TCK` and logical CPU count.
- [ ] Complete owner-presence pointer/keyboard acceptance and test with a
      daily local player; synthetic MPRIS remains a fixture.
- [ ] Decide with the owner whether Observatory is polished enough for public
      presentation. It remains a reversible Functional / Experimental lead.
- [ ] Resolve the historical Qt/Quickshell package alignment before any
      production stability claim.

## Runtime exploration and persistent evidence — current

- [x] Move regenerated visual evidence out of `/tmp` into persistent XDG
      state, organized by intervention and exact shell configuration commit,
      with a `latest` reference.
- [x] Verify the registered CachyOS Noctalia runtime after reboot, start an
      isolated Observatory session, exercise the real selector/plugin panels,
      and restore the historical shell without leaving test processes.
- [x] Map the exact Noctalia v5.6 bar, dock, plugin, desktop-transform and
      panel implementations against upstream tag `v5.6.0` / `a5444b9`.
- [x] Identify the global bar capsule cross-size as a concrete extension
      boundary and map the responsible v5.6 implementation.
- [x] Build a clean upstream reference and a separately patched runtime in an
      isolated user-owned Meson/Ninja environment.
- [x] Apply and execute the per-group `capsule_thickness` patch in an isolated
      session; validate schema round-trip, focused tests, two-output layout,
      synthetic fullscreen and exact shell recovery.
- [ ] Compare the complete CachyOS package patch set with upstream and add
      native Settings support before considering a derived runtime.
- [ ] Complete physical pointer/keyboard acceptance and owner review;
      current captures and fullscreen checks remain Functional / Experimental.

## Private alpha and everyday session — current

- [x] Add a single opt-in `private-alpha` command that resolves the registered
      patched runtime and its persistent assets without login autostart.
- [x] Keep official and experimental runtime registrations separate and
      preserve native Settings as the authority for user layout changes.
- [x] Seed portable everyday favorites from installed desktop entries only,
      omitting unavailable applications and avoiding host-specific commands.
- [x] Make everyday dock/bar zones non-overlapping with tiled windows and keep
      gaming smart auto-hide as a separate behaviour policy.
- [x] Remove duplicate media from the everyday desktop scene through a
      temporary session policy while keeping user widget settings unchanged.
- [x] Exercise launcher, Settings, widget editor, control center, Media Ribbon,
      tiled windows, fullscreen and recovery on the live patched runtime.
- [x] Preserve regenerated evidence under persistent XDG state for the alpha;
      screenshots identify the current configuration and are not historical
      replacements.
- [ ] Complete owner-presence pointer/keyboard acceptance and a daily local
      player run; the current alpha remains Functional / Experimental.
- [ ] Decide with the owner whether Observatory and the everyday behaviour are
      polished enough for broader private use; no login promotion is allowed.

## Product review and selective reconstruction

- [x] Rebuild Studio around sections, a pending review, explicit Apply/Discard
      and bounded rollback through native Settings.
- [x] Recheck Studio in the nested compositor at 1366×768, a rotated 1080×1920
      output and a 2560×1440 output at 1.25 scale.
- [x] Preserve real dock thumbnails and correct the overlapping dock tooltip
      in patch 0007. Exercise arrow navigation, activation and cancellation.
- [x] Review the redistributable Viaduct and Paper defaults with isolated
      browser, editor, file manager and terminal clients.
- [ ] Add crash recovery for in-flight transactions and a richer adaptive
      preview when the native host supports them.
- [ ] Verify first-run discovery and keyboard focus throughout Settings,
      Studio, workspace switching and the launcher.
- [ ] Retest missing DesktopEntry, long gallery lists, display changes and
      native notification/clipboard workflows before broader private use.
- [ ] Review the remaining product gaps and artistic acceptance with the owner.
      See [product review](audit/product-review.md).

## Visual language and everyday integration — current

- [x] Add a labelled native field guide for launcher, terminal, files, browser,
      workspaces, audio, notifications, clipboard, Settings and STUDIO without
      introducing a second command runner or preference writer.
- [x] Expose the guide and native audio/media/clipboard shortcuts in every
      creative Noctalia profile.
- [x] Separate applied composition state from pending STUDIO selections in the
      live panel header.
- [x] Keep application integration bounded to the existing session-scoped
      GTK/Kitty profile; leave Qt and Firefox native or profile-scoped.
- [ ] Complete owner-presence pointer and keyboard acceptance in the isolated
      alpha, including focus restoration and missing-application feedback.
- [ ] Add a persistent crash journal for interrupted STUDIO transactions
      without creating a competing Settings authority.
- [ ] Revisit the bar/dock visual language and icon-family decision with
      full-resolution application captures; the current result remains
      Functional / Experimental, not Accepted.

## Development recovery and spatial desktop — historical checkpoint

- [x] Recover a real nested Wayland review path after the `CBackend::create()`
      failure by using the existing parent Wayland socket, a short private
      runtime directory, `start-hyprland`, isolated D-Bus and `grim` capture.
- [x] Add `scripts/nested-review.sh` as the reproducible, non-personal input
      harness for future graphical tests.
- [x] Re-run Noctalia v5.6.0 with the patched runtime, isolated configuration,
      real bar/dock surfaces and the local After Hours plugin; regenerated
      evidence is stored outside `/tmp` and is labelled as new evidence.
- [x] Correct the Guide panel's discarded status content, unsupported glyphs,
      fixed-height clipping and misleading workspace route; add a real native
      window-switcher route without duplicating Settings.
- [x] Point the registered experimental runtime at the newest compiled
      `build/group-panel` artifact after detecting that the previous binary
      lacked the 0002 schema at runtime; validate the application target and
      record the missing temporary test prefix separately.
- This checkpoint ended with a missing header prefix and only the event
  socket available. The private beta review below supersedes those findings.

## Private beta technical candidate — current

- [x] Replay ten runtime patches from the pinned Noctalia tag, audit the
      release and assets, and run all 207 Meson tests. Keep the separately
      registered CachyOS package and previous experimental builds.
- [x] Verify private child IPC and real keyboard, pointer, application and
      output identities. Test abrupt review exit and exact session recovery.
- [x] Use live layouts for overview, switch workspace, activate, move and
      close exact clients. Retain the native dock gallery's budgeted,
      paginated thumbnail capture.
- [x] Open actual applications, Settings and native services through
      discoverable routes. Review Guide in Spanish at high contrast and
      expanded text size. Verify Kitty and Alacritty opt-in color treatment.
- [x] Distinguish Studio draft from applied state and exercise independent
      composition, failure, interruption, conditional undo and persistence.
- [x] Verify fullscreen, everyday, ambient and gaming behavior with
      synthetic clients. Measure runtime and stack CPU and memory separately.
- [x] Exercise local staging, update, user preferences, rollback and opt-in
      recovery. Keep the configuration and experimental release outside the
      checkout.
- [ ] Complete physical interaction and artistic review with the owner.
- [ ] Extend display, disabled-capture, accessibility and i18n coverage.
- [ ] Validate compatible hardware, lock, login, peripherals and real games
      separately, with the necessary authorization.
- [ ] Test a clean Arch install and review licensing for external distribution.

See the [technical gate](audit/private-beta-candidate.md) and
[Fish staging commands](development/beta-stage.md).

## Everyday desktop controls

- [x] Reproduce the foreground terminal dependency. Verify a detached Fish
      start, duplicate rejection, logs and process recovery.
- [x] Connect Super and the configured dock to native search without changing
      existing chords or persisting temporary visibility.
- [x] Offer exact maximize/restore respecting reserved space in Overview.
- [x] Expose relative output positions, offsets, confirmation, timed rollback
      and undo separately from wallpapers and display-specific shell settings.
- [x] Default to Basic when no explicit override exists. Keep Advanced and
      native reset. Test tiled Settings in Spanish.
- [ ] Review physical input, output topology changes on real hardware and
      widget repositioning with the owner.
- [ ] Evaluate optional Hyprbars with explicit permission for the compatible
      plugin, application-specific decoration exemptions and fullscreen. The
      pinned plugin now has an isolated pointer-validated POC; personal-session
      loading and owner acceptance remain blocked.
- [x] Add an original, opt-in recoverable minimization service through the
      dock/Guide and Overview, with exact identity, origin fallback and stale
      client cleanup. Owner pointer acceptance remains open.
- [x] Persist an explicit position-only display arrangement with compatibility
      checks, preview confirmation and rollback; never auto-apply it.
- [x] Add explicit native previews for supported mode, scale and orientation,
      with version-2 persistence, overlap validation, exact result checks and
      rollback; keep workspace assignment read-only until a safe compositor
      transaction exists.
- [x] Reapply the opt-in Super launcher after a compositor config reload by
      event, with duplicate/conflict guards and no polling writer.

[Everyday controls decisions and boundaries](decisions/0050-everyday-session-and-desktop-controls.md)

## Desktop craft and release continuity — current

- [x] Make private-beta start terminal-independent while retaining a
      foreground diagnostic mode, lease ownership, logs and duplicate guards.
- [x] Make restore idempotent for already-active managed user services and add
      a fail-closed stale-record cleanup path.
- [x] Add explicit native-profile migration between stopped private prefixes,
      with target backup, TOML validation, exact staged-asset rewriting and
      cache/history/clipboard/STUDIO-transaction exclusions.
- [x] Re-run the current STUDIO compact/draft/recovery fixture at 931×511 and
      preserve Paper as a visual reference without replacing its appearance.
- [ ] Complete physical owner acceptance of the detached launch, display
      changes, optional minimization and visual language.
- [ ] Decide whether traditional title controls justify separately authorized
      Hyprbars work; no third-party compositor plugin is bundled by this
      checkpoint.

See [ADR 0053](decisions/0053-desktop-craft-lifecycle-and-profile-migration.md)
and the [beta staging procedure](development/beta-stage.md).

## Desktop craft final review — current checkpoint

- [x] Re-run the real compact/draft/recovery STUDIO journey on the current
      private release at 931×511 and inspect the resulting images at full size.
- [x] Keep Paper as a verified light reference with real tiled applications,
      Settings and the display transaction surface.
- [x] Remove the overview workspace tooltip that obscured content and wait for
      settled transitions before selecting evidence; exact close, move and
      cross-output tests pass.
- [x] Produce persistent evidence for everyday, Paper, STUDIO, dock gallery,
      overview, minimization, displays, widgets and measurements.
- [x] Measure the final experimental stack with real CLK_TCK, three six-second
      samples per selected phase, CPU, RSS and PSS.
- [ ] Obtain owner physical/artistic acceptance; this checkpoint remains
      Functional/Polished in isolated review and does not promote a default.

## Visual cohesion and everyday polish — current

- [x] Compact the generated calendar composition without overwriting edited
      native widget state or making placement hardware-specific.
- [x] Give Viaduct's utility controls a coherent visible system group while
      retaining native contextual panels.
- [x] Make Basic Settings explicit in the five distributable profiles while
      preserving Advanced and native preference persistence.
- [x] Rework Studio's review sheet to show real wallpaper context, palette
      swatches, bar/dock composition and honest Applied/Draft state at 931×511.
- [x] Re-run everyday, Studio, Ambient Instrument and Settings isolated
      reviews after the visual changes.
- [x] Add an isolated five-appearance matrix and derive first-run Atelier and
      Tidal widget positions from logical output dimensions, removing the
      reproducible 1366×768 clipping without overwriting native state.
- [x] Unify dock icon depth across the five appearances while preserving each
      dock's material shadow, scale and activity indicators.
- [x] Replace Studio's text-only appearance list with real local wallpaper
      samples and structural layout tiles, keeping Applied/Pending and native
      transaction semantics explicit.
- [x] Remove repeated desktop clocks from Paper, Atelier and Tidal; use a
      compact Paper calendar and align their native bar groups by function.
- [x] Fit Paper and Atelier calendar seeds to short logical outputs with the
      native two-dimensional widget box path, preserving edited Settings state.
- [x] Compile and exercise the pinned Hyprbars controls only in the verified
      nested compositor; keep the ABI-sensitive third-party plugin out of the
      private release.
- [x] Use the native workspace Focus Hint style to add focused-application
      context without duplicating the dock or global window titles.
- [x] Keep Basic Settings focused on everyday native routes while preserving
      the complete registry through Advanced, search and the current page;
      do not add a competing After Hours settings writer.
- [x] Give the existing everyday, ambient and gaming behavior modes distinct
      first-run calendar density without rewriting edited native widgets.
- [x] Localize STUDIO's states, actions and preview copy through the native
      plugin catalog, keeping product names and Settings authority intact.
- [x] Localize spatial overview, media ribbon and Ambient Instrument status
      copy through the native plugin catalog without changing compositor or
      MPRIS identifiers.
- [x] Give STUDIO choice tiles real visual hierarchy with local samples,
      palette markers and Applied/Pending state without changing its native
      transaction authority.
- [x] Integrate Viaduct's launcher, workspaces and Overview into a restrained
      native field bar while preserving Guide, system controls and exclusive
      space.
- [x] Add a first-run Viaduct ambient field that places the existing MPRIS
      widget beside a softened calendar only in wide ambient sessions, with a
      calendar-only narrow fallback and native Settings authority.
- [x] Make Ambient Instrument's existing material option effective, allowing
      Viaduct's wide ambient scene to use an open desktop field while keeping
      the material-backed default and localized Settings labels.
- [x] Align the Viaduct open media field to the calendar axis and add a
      restrained editorial text plane without enclosing the cover again.
- [x] Use the existing compact calendar density for first-run ambient fields,
      preserving native layouts and the three behavior modes.
- [x] Replace STUDIO's joined state summary with compact Applied/Draft chips
      for the three independent composition decisions.
- [ ] Obtain owner acceptance of the visual language and physical input;
      current classification remains Functional/Experimental.

See [ADR 0054](decisions/0054-visual-cohesion-and-everyday-polish.md) and the
[continuity note](development/visual-cohesion-continuity.md).

## Desktop capabilities and private release consolidation

- [x] Add an optional traditional-controls bridge for close,
      maximize/restore and recoverable minimize, with exact client identity
      checks and isolated Hyprbars validation.
- [x] Consolidate audited release installation and update behind the existing
      `after-hours.py` wrapper, preserving `current`, `previous`, profile
      backups, rollback and explicit start/restore.
- [x] Add the optional System Atlas widget using Noctalia's native monitor
      service for CPU/RAM and opt-in GPU, storage and network metrics.
- [x] Split System Atlas into independently placeable native desktop widgets
      and give each entry a distinct localized label in the native picker.
- [x] Add the isolated, typed compositor-preferences surface with reversible
      apply/reset and preserve externally changed options during recovery.
- [x] Validate the optional Hyprbars controls through real pointer button
      events, including maximize/restore, minimize/recover, close and a focus
      race against a second synthetic client.
- [ ] Obtain owner acceptance for title controls and System Atlas composition;
      neither is promoted to the default experience.
- [x] Repeat the clean install/update/rollback fixture with two manifests
      from revisions whose fourteen-patch series match exactly, then select
      private release `3ec983cb94e8-c747770a9fe4` while preserving the
      previous release as rollback.

See [ADR 0072](decisions/0072-desktop-capabilities-product-consolidation.md)
and the [beta staging procedure](development/beta-stage.md).

### Follow-up: 15-patch private release and desktop widget validation

- [x] Re-audit and run the complete v5.6 runtime release suite (207/207)
      with the pinned fifteen-patch series and persist its build manifest
      beside the staged artifact.
- [x] Exercise compositor preferences through pointer Apply, restart
      persistence, baseline restore and profile cleanup in nested Hyprland.
- [x] Verify all five System Atlas modules through the native picker and
      editor; fix GPU tile overflow, redundant combined-widget material,
      expanded detail clipping and a real Luau regression.
- [x] Re-run Hyprbars pointer actions and focus-race protection using two
      synthetic clients and the current private release runtime.
- [x] Capture the clicked window's maximized state in the optional Hyprbars
      action and verify delayed restore while focus moves to another client;
      see [ADR 0075](decisions/0075-hyprbars-press-time-maximize-state.md).
- [x] Run the final source revision through the unified install/update/rollback
      fixture and select it as the stopped private candidate
      (023892f1604f-2d2a2266f2c4); owner daily and artistic acceptance remain
      separate.
- [x] Fit the minimized-window panel to its content using Noctalia's native
      content-height contract, cap long lists at 320 logical pixels, and
      recheck one/two-window states plus exact restore in the isolated review.
- [x] Re-run isolated install/update/rollback on the revised source package
      and select `d5ccfcc65932-2d2a2266f2c4`, retaining `023892f1604f-2d2a2266f2c4`
      as the stopped private rollback.

This checkpoint is documented in
[beta-candidate progress](development/beta-candidate-progress.md).

## Desktop experience and composition

- [x] Add reusable Minimal, Everyday, Ambient and System widget layouts,
      preserving Noctalia's editor and Settings as the placement authority.
- [x] Add an explicit Draft/Apply/Discard flow, Undo, interruption recovery,
      bounded saved layouts and validated clipboard import plus JSON export,
      without changing widget settings, order, favorites or appearance choices.
- [x] Route an After Hours Tools tile from the native Control Center to the
      widget editor, compositions, Displays, compositor preferences, STUDIO,
      Guide and native Settings across all five appearances.
- [x] Extend the existing typed compositor-preferences panel with pointer
      acceleration and keyboard repeat rate/delay, including Apply, persistence,
      baseline reset and preservation of later external changes.
- [x] Validate the routes and composition transaction with virtual pointer
      interaction in isolated Hyprland at 1366×768; validate preference values
      against Hyprland and persistence across a Noctalia restart.
- [x] Preserve explicit disabled-widget values through built-in and saved
      composition apply/undo, and reset the saved-name input after each
      successful save; cover both as pointer-driven regressions.
- [x] Verify Control Center, Desktop Tools, widget-editor Escape and reachable
      composition controls on a compact 931×511 logical output. Descriptive
      copy is still crowded at this size and needs visual refinement.
- [x] Record matched three-window CPU/RSS/PSS samples for a multi-widget
      composition, Control Center, hidden widgets, occupied desktop, overview
      open/closed and synthetic fullscreen. Measurements are isolated-session
      observations, not gaming benchmarks.
- [x] Stage a stopped private release from the current source commit using the
      re-audited existing 15-patch runtime; keep the prior private release as
      rollback and the official runtime untouched.
- [ ] Obtain owner acceptance through physical everyday use; the new surfaces
      remain Functional/Experimental.

The composition manager only touches recognized clock, calendar, Ambient
Instrument and System Atlas instances. It changes visibility and placement,
not widget creation, per-widget settings, order or output assignment. The
saved library is bounded to eight schema-versioned layouts and maps normalized
coordinates by sorted output role. Its journal provides conditional recovery,
not an atomic multi-key write. See [ADR 0074](decisions/0074-desktop-tools-and-reusable-widget-compositions.md).

### Daily driver feature closure · 2026-12-15

- [x] Recognize native `media_player` and `sysmon` widgets as composition
      roles; expose missing-role guidance and an explicit partial-apply state.
- [x] Keep Desktop Tools connected to native System and Clipboard surfaces,
      display the actual session mode, and report failed routes.
- [x] Add capability-gated tap-to-click, disable-while-typing and clickfinger
      controls through the existing reversible compositor-preferences API.
- [x] Remove the CachyOS-only assumption from the optional Fastfetch logo.
- [x] Re-audit and select the plugin-only update as a stopped private release
      with the prior candidate available through rollback.
- [x] Re-run the principal composition, tools-route and compact-layout flows
      against the staged binary inside verified nested Hyprland.
- [x] Complete the missing Clock/System Monitor journey through the native
      widget editor; apply Ambient, Everyday and System with live widgets,
      preserve unrelated preferences and verify persistence after restart.
- [x] Recheck System Atlas's native picker, compact/expanded layouts and
      optional detail rows at full resolution; investigate the earlier
      clipping report against the current release.
- [x] Re-run optional Hyprbars controls only in nested Hyprland with two
      identified synthetic clients and verify exact-target actions.
- [x] Clarify the current same-host distribution validation and the clean
      Arch, shared-library, x86_64_v4 and project-license blockers.
- [ ] Refine compact explanatory copy after owner review; essential controls
      are reachable at 931×511 but density remains Experimental.
- [ ] Validate touchpad behavior on physical hardware and build/test on a clean
      second distribution before broadening compatibility claims.
- [ ] Obtain project-wide license direction and owner artistic acceptance
      before any public release.

#### Focused follow-up · 2026-12-16

- [x] Refine System Atlas detail hierarchy into labeled rows and localize the
      storage usage wording; validate actual Noctalia rendering at desktop and
      compact logical sizes.
- [x] Exercise the optional Hyprbars CSD exemption and verify that the hidden
      bar releases its reserved window extent without removing the decoration
      object or adding a global rule.
- [x] Verify a real guarded titlebar-button click on a synthetic 1.25-scale
      headless output; keep this plugin-only result distinct from full-session
      fractional-scale validation.
- [x] Stage and select the source revision as a stopped private release while
      preserving the prior release and a profile backup.
- [ ] Validate Hyprbars and the CSD rule in a full Noctalia physical session;
      the plugin remains Experimental and is not included in the normal beta.
- [ ] Obtain owner acceptance of System Atlas's revised composition.

### Daily Driver feature-closure recheck · 2026-12-16

- [x] Reproduce the terminal-bound foreground lifecycle in an isolated PTY
      and verify detached Fish start, hangup survival, duplicate guards,
      setting preservation, manual restore and crash recovery.
- [x] Recheck Super-left/right tap and chords, launcher typing, temporary
      auto-hide dock reveal/restore, overview, widget editing and per-output
      fullscreen in isolated Hyprland.
- [x] Verify Basic Settings default and persistence of the native Advanced
      switch without rewriting the owner's stored preference.
- [x] Confirm the graphical Displays route is visible in Launcher search and
      Desktop Tools; exercise preview/keep/revert, stale-layout protection and
      watchdog rollback after runtime exit.
- [x] Exercise native System and Clipboard routes from Desktop Tools using
      only synthetic clipboard content.
- [x] Re-run native-widget composition completion on the selected release at
      1366×768: add Clock and System Monitor through the native editor's Done
      action, apply Ambient/Everyday/System with live widgets, preserve existing
      widget settings and dock favorites, and verify persistence after restart.
- [x] Increase the optional, unbundled Hyprbars targets to 24 logical pixels
      and titlebar height to 36; test tiled pointer actions, floating
      maximize/restore through the identity-scoped service, fullscreen refusal,
      minimize/recovery, CSD handling, plugin reload and fractional-scale
      plugin input.
- [x] Capture the maximize state at pointer press so a delayed restore cannot
      be reinterpreted after focus changes (ADR 0075, `f5ab285`).
- [ ] Keep Hyprbars Experimental; floating-button hit-testing, a full-session
      fractional-scale test and physical owner acceptance are outstanding.
- [ ] Test installation on a clean second distribution and resolve project-
      wide licensing/distribution decisions before any broader release.

The private release selected for these tests remains `72439abeb7a8-2d2a2266f2c4`
and is stopped. The Hyprbars geometry refinement is an optional repository
change and is not staged into that release.

### Application integration and distribution follow-up · 2026-12-16

- [x] Run Firefox, Dolphin, Kate and Zenity 4 with isolated profiles and
      synthetic content in the current nested Private Alpha.
- [x] Verify that process-scoped GTK_THEME changes a GTK 3 client, while the
      tested GTK 4/libadwaita Zenity remains light and Qt/KDE apps remain native.
- [x] Recheck existing Kitty, new Kitty and Alacritty palette behavior across
      a Paper light-scheme change; fix the stale Guide test target.
- [x] Verify that release preflight accepts the exact manifest revision and
      rejects implicit reuse against a newer checkout.
- [ ] Validate application appearance after a fresh owner-reviewed UWSM
      session; do not broaden GTK/libadwaita or Qt support based on nested
      process-scoped tests.
- [ ] Test a clean Arch session, then another distribution only if its
      supported Hyprland/Lua ABI and linked libraries can be exercised.
- [ ] Resolve project-wide licensing and per-resource redistribution rights
      before preparing a public package.

See the follow-up in
[`phase-13-application-integration.md`](audit/phase-13-application-integration.md)
and the provenance note in [`beta-stage.md`](development/beta-stage.md).

### Daily driver packaging closure · 2026-12-16

- [x] Include the beta manager implementation beside its staged entry-point
      wrapper and reject source revisions that contain only one side of the
      pair.
- [x] Exercise packaged `status` and `rollback` against disposable staged
      releases; verify package `plan` reports that source checkout/build
      operations need the Git checkout.
- [x] Clarify the current Noctalia beta dependencies, the retained historical
      shell, the verified/expected/unsupported/unknown compatibility matrix,
      and the separate x86_64_v4 recovery binary.
- [x] Correct the patch-count attribution from five to fifteen and add the
      opt-in launch/restore route to the root entry documentation.
- [ ] Keep clean-Arch validation and project-wide licensing/per-resource
      redistribution review open; no public distribution rights are asserted.

### Private beta behavior-mode switching · 2026-12-16

- [x] Make the existing everyday, ambient and gaming modes selectable from
      Desktop Tools without adding another settings store.
- [x] Bind a mode restart to the exact staged runtime, profile, compositor
      lease and Noctalia PID/start identity; serialize it and keep a private
      transition log.
- [x] Reuse restore, detached start, supervisor and crash-recovery paths;
      preserve native profile, widgets, favorites and the existing app-color
      and Super-launcher opt-ins.
- [x] Exercise Everyday → Ambient through the packaged Desktop Tools pointer
      selector, then Gaming → Everyday through the packaged manager. Verify a
      new runtime identity, retained dock settings and caller XDG environment.
- [x] Complete selector open, Escape, draft selection and Apply in nested
      Hyprland; physical owner review remains separate.

See [ADR 0076](decisions/0076-private-beta-behavior-mode-switch.md) and the
[Fish staging commands](development/beta-stage.md).
