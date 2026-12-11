# POC — per-group capsule thickness for Noctalia 5.6

Status: review-only design POC. It is not applied to the authorized CachyOS
binary, not compiled and not executed.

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

## Required validation before any build or adoption

- Compare the CachyOS package source/patch set with upstream `a5444b9`.
- Build in an explicitly authorized development environment with Meson/Ninja
  and the package's development dependencies.
- Check schema round-trip and native Settings persistence.
- Test horizontal and vertical bars, monitor overrides, ghost capsules, tray,
  accordion start/end directions, hover areas and fractional scaling.
- Test `reserve_space`, auto-hide, fullscreen on one output and fullscreen on
  multiple outputs.
- Compare CPU/RSS/PSS and restore the authorized runtime after the test.

The current workspace intentionally lacks Meson and Ninja. No dependency was
installed and no binary was replaced. This POC therefore remains
**Experimental**, not Functional, Polished or Accepted.
