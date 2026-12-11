# POC — per-group capsule thickness for Noctalia 5.6

Status: applied as a reproducible experimental patch against a clean upstream
checkout. It is not applied to the authorized CachyOS binary and is not a
default After Hours runtime.

Upstream reference: Noctalia `v5.6.0`, commit `a5444b9`.

## Proposed source changes

1. Add `std::optional<float> capsuleThickness` to
   `BarCapsuleGroupStyle` in `src/config/config_types.h`.
2. Add the same optional field to `WidgetBarCapsuleSpec`.
3. Add `capsule_thickness` to `barCapsuleGroupSchema()` using the existing
   `kBarCapsuleThicknessRange`.
4. Copy the group value in `capsuleSpecFromGroup()` and serialize it in the
   `std::vector<BarCapsuleGroupStyle>` branch of `config_overrides.cpp`.
5. In `layoutBarSections()`, preserve the existing global value as fallback,
   but compute `runCapsuleCross` from
   `run.spec.capsuleThickness.value_or(instance.barConfig.capsuleThickness)`.
   Use it for the run shell, accordion clip and group hover targets.
6. Use the widget's optional value for ghost capsule hit targets. Keep the
   tray's existing bar-global geometry until its own cross-size contract is
   reviewed.

## Compatibility behavior

Existing TOML remains valid. Groups without `capsule_thickness` use the
current global value, so the first runtime experiment can enable the field for
one group at a time.

## Validation completed

- The clean upstream reference and the patched checkout both built 861/861
  targets using Meson 1.12.1 and Ninja 1.13.2 from an isolated user tool
  environment.
- The `capsule_group_style_persist_test`, `capsule_group_lane_override_test`
  and `capsule_group_reconcile_test` executables passed directly. This
  checkout does not register those target names with Meson's test runner, so
  no broader `meson test` suite result is claimed.
- The patched runtime accepted `capsule_thickness` values `0.62`, `0.44`,
  `0.52` and `0.76`, exported them again, and ran on both active outputs.
- Synthetic one-output and simultaneous fullscreen returned to normal; the
  session restored SwayNC, the original profile checksum and workspaces 6/1.
- Ten-second samples measured 1.800% of one logical CPU (0.112% total),
  RSS 230952 KiB and PSS 136764 KiB for the official runtime; the patched
  sample measured 1.900% (0.119% total), RSS 230592 KiB and PSS 136512 KiB.
  These are indicative process samples, not gaming benchmarks.

## Remaining validation

Native Settings 5.6 has no editor for this new optional group property. It is
therefore not yet safe to claim complete GUI persistence. The experiment also
does not yet cover vertical bars, fractional scale, hotplug, owner-led pointer
and keyboard acceptance, or package-source equivalence.

The build tools were prepared in an isolated user-owned environment. No system
dependency was installed and no official binary was replaced. This POC is
therefore **Functional / Experimental**, not Polished or Accepted.
