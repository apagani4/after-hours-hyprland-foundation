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

## Phase 03 — composition and identity (current)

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
