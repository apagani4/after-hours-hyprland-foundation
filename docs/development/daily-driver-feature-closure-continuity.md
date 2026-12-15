# Daily Driver Feature Closure — Continuity

## Current checkpoint

- Branch: `experiment/foundation-noctalia`.
- Source commit: `72439abeb7a884d347de21fc6b1e1a88019f2ba9`.
- Selected private release: `72439abeb7a8-2d2a2266f2c4`.
- Previous release: `eec05f9cbff8-2d2a2266f2c4`.
- Runtime: Noctalia v5.6.0, upstream `a5444b9a2c2bc7c1aed5c59298a268e45de14055`, patches 0001–0015, executable SHA-256 `2d2a2266f2c4e2a2e09e3edb27f16210b38a09b596f3080a9a33f755e52439e1`.
- Private profile/session: stopped after release selection; no login activation.
- Persistent evidence: `after-hours/previews/daily-driver-feature-closure/72439ab/`; `latest` points here.

## Completed in the focused follow-up

- System Atlas 0.3.0 now presents optional temperature, storage and network
  details as separate aligned rows, and uses the English/Spanish catalogs for
  storage status wording.
- The real Noctalia widget editor and composite were exercised at 1366×768 and
  931×511 logical sizes. Picker labels, compact/expanded layouts, live settings
  and logs passed; no clipping or Luau runtime error was observed.
- Hyprbars' `hyprbars:no_bar` behavior was tested with an isolated GTK CSD
  window. The hidden decoration releases its 32-pixel reservation while the
  plugin object stays attached. No global rule was installed.
- The pinned optional Hyprbars binary was loaded in a separate headless nested
  compositor at scale 1.25. Its real virtual-pointer button dispatch passed.
- Release `72439ab...` was staged and selected privately, with the stopped
  profile backed up and the previous release retained.

## Validation boundaries

- Hyprbars remains Experimental, is not bundled or loaded by the normal beta,
  and has no physical-session acceptance.
- The scale-1.25 button test is plugin-only. The full Noctalia test fixture
  reloads monitor configuration during startup and therefore does not yet
  retain its dynamically created fractional output.
- System Atlas remains Functional; visual acceptance belongs to the owner.
- Meson 207/207 is the previously recorded runtime suite result. No runtime
  C++ or patch source changed in this follow-up, so it was not rerun.
- Clean-install portability, a second distribution, full project license
  direction and public distribution rights remain open.

## Next useful work

1. Keep the optional titlebar plugin out of the default beta until its CSD
   policy and physical interaction are approved.
2. Obtain owner feedback on System Atlas at ordinary viewing scale.
3. Continue the existing beta portability/install review; do not broaden
   compatibility claims based on same-host staging alone.

## Recovery

The private profile is stopped. `python3 scripts/after-hours.py status` reports
the selected and previous releases. To restore the previous release, run
`python3 scripts/after-hours.py rollback` from the checkout; to restore the
historical desktop after an active test session, use
`python3 scripts/after-hours.py restore`. Do not load Hyprbars in a personal
compositor.
