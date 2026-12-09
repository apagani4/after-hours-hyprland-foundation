# ADR 0026 — Run a native Noctalia graphical study without promotion

Date: 2026-12-09

Status: Accepted for reversible experiment; not approved as the default shell.

## Context

The configuration-only Noctalia foundation was insufficient evidence for a
visual decision. The owner authorized one temporary, reversible graphical
test, provided that the official CachyOS package could be used without a
system installation or partial upgrade. The active Quickshell shell, SwayNC
and Hyprpaper must remain recoverable, and Noctalia must not be enabled at
login.

## Alternatives

1. Keep evaluating only through the JSON-to-TOML adapter. This is safest but
   cannot evaluate the native settings, dock, widgets or real layer behaviour.
2. Install Noctalia and replace session services. This would give stronger
   evidence but is unnecessary for the first visual decision and adds package
   and ownership risk.
3. Execute the already inspected official CachyOS binary in an isolated XDG
   tree. This tests the real native surfaces while keeping the host package
   graph and login configuration unchanged.

## Decision

Use alternative 3. `scripts/noctalia-preview.sh` creates a temporary XDG
configuration, state, cache and data tree, validates the generated TOML,
copies the original After Hours palette and layers
`integrations/noctalia/profiles/after-hours-study.toml` over the adapter seed.
The script refuses to run beside the After Hours Quickshell process and runs
Noctalia in the foreground so Ctrl-C identifies and stops the exact temporary
process. It does not stop or modify SwayNC, Hyprpaper, Hyprland or login units.

The study profile intentionally uses Noctalia-native primitives rather than a
recoloring of the old shell: grouped 44 px bar, content-sized 56 px dock,
real control-center shortcuts, and optional clock/calendar widgets. The
calendar width was corrected from 330 to 400 logical pixels after capture
inspection. `plugins.auto_update = "none"` is set in the study profile; no
plugin was enabled or executed.

During the disposable study, Noctalia's native Settings and widget editor are
the authority. The After Hours adapter is not rerun while those surfaces are
being explored, preventing two writers from silently reverting each other.

## Evidence and quality gate

The real binary rendered per-output bars and docks, launcher results with
desktop-entry icons, an audio control center with output/input controls, a
native Settings window, and the desktop-widget editor. Full-resolution
captures were inspected; a clipped calendar was corrected and recaptured.
The state remains `Functional / Experimental`. It is not `Polished` or
`Accepted` because human pointer/keyboard acceptance and owner approval are
still pending, and the DP-3 special workspace was excluded from representative
captures to avoid exposing private content.

The 20-second measurements recorded in the accompanying audit were not used
to claim a gaming improvement. Noctalia used less RSS/PSS than the restored
Quickshell process in this sample but more process CPU; the comparison is
diagnostic, not a controlled benchmark.

## Reversal

Interrupt the temporary preview, run the existing `scripts/shell-mode.sh
quickshell` recovery command, and verify the Quickshell layers. Do not copy
the temporary XDG tree into the user configuration and do not enable a login
unit. The main branch and previous experimental worktrees remain unchanged.
