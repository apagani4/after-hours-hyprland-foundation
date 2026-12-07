# Roadmap

## Phase 01 — architecture and visual exploration (current)

- [x] Compare Quickshell, AGS/Astal, Waybar and Eww availability and tradeoffs.
- [x] Execute an isolated QtQuick prototype and keep Waybar as fallback.
- [x] Capture three visual directions without changing the active shell.
- [x] Establish centralized prototype tokens and measure local client cost.
- [ ] Port the selected prototype to the installed Quickshell package after
      interactive installation approval is available.

## Foundation — current

- [x] Audit the running compositor, session manager, portals, audio and GPU.
- [x] Make monitor modes, layout, workspace policy and VRR policy explicit.
- [x] Create reversible host backup and record limitations.
- [x] Establish repository rules, structure, installer design and ADRs.
- [x] Smoke-test Wayland screenshot and clipboard paths.
- [x] Create a minimal Waybar prototype without making it the final UI.

## Architecture prototype

- [ ] Install/pin Quickshell only after documenting its dependency delta.
- [ ] Build equivalent clock/workspace/audio/network prototypes on Quickshell
      and Waybar.
- [ ] Measure idle and animation behavior with a repeatable protocol.
- [ ] Decide the final shell and record the decision revision.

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
