# After Hours Hyprland

An original, modular Hyprland environment by Andrés Pagani, aimed at Arch
Linux and CachyOS. The visual language is inspired by night jazz, urban
illustration, collage, printmaking, and controlled dark glass — not a clone of
any reference configuration.

## Phase 1 status

The live PCCASA session now uses explicit dual-monitor modes:

- DP-1 / Lenovo C24-20: `1920x1080@74.97`, left, VRR disabled.
- DP-3 / LG UltraGear: `1920x1080@143.98`, right and primary, fullscreen-only
  VRR policy (`vrr=2`).
- Workspaces 1–5 are persistent on DP-3; 6–10 are persistent on DP-1.

The active session is launched through UWSM from Plasma Login Manager. No
login method was changed. See [the audit](docs/audit/phase-1-foundation.md)
and [the architecture decision](docs/decisions/0001-shell-architecture.md).

Phase 01 visual and architecture exploration adds an executable QtQuick study
with three switchable directions in [the prototype](prototypes/qtquick/README.md).
The current recommendation is now accepted for implementation: Quickshell as
the expressive primary shell, Waybar as fallback, and independent utilities
where they are simpler. See [ADR 0003](docs/decisions/0003-shell-architecture-phase-01.md)
and [the phase audit](docs/audit/phase-2-architecture-visual.md).

## Repository layout

```text
config/       portable Hyprland and component configuration
hardware/     host adaptations and examples
personal/     user-owned choices, never required by the base install
components/   future shell, notifications, launcher and control surfaces
scripts/      install, rollback and diagnostics
prototypes/   deliberately small architecture experiments
docs/         decisions, audits and roadmap
tests/        validation checks
assets/       publishable assets with provenance records
```

## Safety

The repository does not replace the live configuration automatically. The
installer supports `--dry-run`, creates timestamped backups, and has a paired
rollback path. Read the scripts and documentation before applying changes.

## Current limitations

This phase establishes the foundation; it does not implement the final
art-directed shell. Clipboard history, a dedicated lock/idle policy, audio
input UI, and framework prototypes beyond the Waybar smoke test remain open
work. The keyboard layout remains the existing `us` setting until the physical
layout is confirmed.
