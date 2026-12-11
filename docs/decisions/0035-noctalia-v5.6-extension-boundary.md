# ADR 0035 — Noctalia v5.6 extension boundary

## Estado

Functional / Experimental. The source investigation is complete, but no
derived runtime or source patch has been built or executed.

## Contexto

The post-reboot live review required identifying a limitation that could
prevent After Hours from developing a more expressive bar without repeatedly
rebuilding the shell. The exact authorized runtime was inspected against the
official Noctalia `v5.6.0` source tag (`a5444b9`).

## Decisión

Keep Noctalia's native configuration and the original After Hours plugin as
the current live path. Treat per-group capsule thickness as the first
candidate for a localized upstream patch, but defer compilation until an
authorized build environment is available. Do not fork the runtime and do not
replace the registered binary in this mission.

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
- Installing Meson/Ninja or replacing the package: outside the scoped
  authorization and unnecessary before the patch is reviewed.

## Reversal

No runtime binary, live shell startup, system package, compositor security
setting or historical shell configuration was changed. The only tracked
changes are documentation, evidence policy and audit metadata. Removing the
local documentation commit restores the repository state; the isolated
Noctalia state remains outside the repository and the historical shell is
available through `main/d2a7b37` and Waybar.
