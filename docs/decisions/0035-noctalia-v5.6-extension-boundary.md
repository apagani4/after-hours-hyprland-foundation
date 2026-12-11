# ADR 0035 — Noctalia v5.6 extension boundary

## Estado

Functional / Experimental. The source investigation and the first isolated
runtime modification are complete. The modified runtime is not the default and
the owner has not accepted the visual direction.

## Contexto

The post-reboot live review required identifying a limitation that could
prevent After Hours from developing a more expressive bar without repeatedly
rebuilding the shell. The exact authorized runtime was inspected against the
official Noctalia `v5.6.0` source tag (`a5444b9`).

## Decisión

Keep Noctalia's native configuration and the original After Hours plugin as
the current live path. Implement per-group capsule thickness as a small,
separately applied patch against upstream `a5444b9`, build it with an isolated
user-owned toolchain, and execute it only through the reversible experimental
session. Do not fork the runtime wholesale and do not replace the registered
official binary.

## Justificación

Noctalia's bar model has a global `capsuleThickness`, while group styles do
not. `layoutBarSections` computes one cross-axis size for all capsule runs.
This is a concrete compositional limit: group hierarchy can change color,
padding and spacing, but not scale. A plugin cannot solve it because plugins
are hosted inside the existing bar layout and focus/scroll controls are
filtered from bar trees.

The smallest useful follow-up would add an optional group-level thickness to
the configuration schema, resolved widget capsule specification and run-local
layout calculation, with serialization and backward-compatible fallback to
the global value. It must also check ghost capsule hit targets, tray geometry,
accordion clipping and monitor overrides.

## Alternatives rejected for now

- More palette or spacing changes: they do not address the structural limit.
- A second plugin-only bar: duplicates ownership and cannot change native
  capsule geometry.
- A full Noctalia fork: disproportionate maintenance and packaging cost.
- Replacing the official package: unnecessary and unsafe for this experiment;
  the patched executable is selected only with `--runtime`.

## Reversal

The official registered runtime, historical shell and system packages were not
changed. The temporary experiment changed only the isolated Noctalia profile,
which was backed up and restored byte-for-byte, and used synthetic windows on
workspaces that were returned to 6 and 1. Removing the patch and its
development documentation restores the repository state; the official runtime
and Waybar remain recovery paths.

Validation performed: reference build 861/861; patched build 861/861;
`capsule_group_style_persist_test`, `capsule_group_lane_override_test` and
`capsule_group_reconcile_test` passed; patched `config validate` and export
preserved `0.62`, `0.44`, `0.52` and `0.76`; one-output and simultaneous
synthetic fullscreen returned to `fullscreen=0`; SwayNC was restored after the
session.
