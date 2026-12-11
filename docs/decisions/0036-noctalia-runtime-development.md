# ADR 0036 — Isolated Noctalia runtime development

## Estado

Functional / Experimental. The first localized runtime patch is compiled and
executed in isolation. It is not the default shell, not enabled at login and
not accepted as a public release architecture.

## Contexto

Native Noctalia configuration and plugins could not express a different
cross-axis size for each bar capsule group. The upstream implementation at
`v5.6.0` / `a5444b9` computes one bar-global `capsuleCross` and uses it for
all groups. The existing After Hours visual work therefore needed a practical
way to test a small source change without replacing the authorized CachyOS
runtime.

## Decisión

Maintain a tracked patch series against a fixed upstream revision. The first
patch adds optional `capsule_thickness` to a group, carries it through the
native schema/model/override serializer, and uses a clamped run-local cross
size in bar layout. Unset groups fall back to the existing global value.

Builds and tests run in a user-owned Meson/Ninja environment. The official
CachyOS runtime remains registered and is the recovery path. The patched
binary is selected only with `scripts/noctalia-session.sh --runtime`, with
assets exposed through an isolated runtime-root and no login autostart.

## Evidence

- Clean reference build: 861/861 targets, Noctalia 5.6.0.
- Patched build: 861/861 targets, Noctalia 5.6.0.
- Focused persistence, lane override and reconciliation test executables
  passed directly. They are build targets in this checkout rather than names
  registered with Meson's test runner, so this is not reported as a `meson
  test` suite result.
- Schema validation and export preserved `0.62`, `0.44`, `0.52` and `0.76`.
- Real isolated start ran on both outputs; synthetic fullscreen on one and
  both outputs returned to normal and restored the historical shell.
- Official ten-second sample: 1.800% of one logical CPU, 0.112% total,
  RSS 230952 KiB, PSS 136764 KiB.
- Patched ten-second sample: 1.900% of one logical CPU, 0.119% total,
  RSS 230592 KiB, PSS 136512 KiB.

These are indicative shell-process measurements, not gaming or GPU claims.

## Alternatives

- Keep configuration-only: safest, but cannot express group scale hierarchy.
- Use a plugin: suitable for panels and widgets, but unable to alter native
  bar layout.
- Fork all of Noctalia: rejected as disproportionate for one boundary.
- Maintain a small patch series: selected because it is reviewable,
  reversible and directly tests the visual boundary.

## Limitations

Noctalia 5.6 Settings does not expose this new property. Vertical bars,
fractional scale, hotplug and physical owner-led pointer/keyboard acceptance
remain open. The local CachyOS package reports `v5.6.0-dirty`; its complete
packaging patch set was not available, so package/source identity is not
claimed.

## Reversal

Stop the experimental session, run `scripts/noctalia-session.sh restore`, and
remove the temporary group fields from the isolated profile. The registered
official runtime, historical Quickshell/Waybar recovery and compositor
configuration remain unchanged. The source change is removed by dropping the
local patch commit; no system package operation is involved.
