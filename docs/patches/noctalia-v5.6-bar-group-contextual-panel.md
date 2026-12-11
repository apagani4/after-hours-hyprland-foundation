# Patch 0002 — bar-group contextual panel action

Status: applied and compiled in the isolated experimental runtime. This is
not applied to the authorized CachyOS binary and is not enabled at login.

Upstream base: Noctalia `v5.6.0`, commit
`a5444b9a2c2bc7c1aed5c59298a268e45de14055`, with patch 0001 applied first.

## Need

Noctalia already exposes anchored panels and per-widget primary-click actions,
but it has no group-level action. A capsule containing related controls must
therefore repeat a panel action in every member or accept each widget's
unrelated default. That limits contextual, spatially continuous bar groups.

## Change

Patch 0002 adds optional `panel` and `panel_context` fields to
`[[bar.<name>.capsule_group]]`. The fields are parsed, carried through
`WidgetBarCapsuleSpec` and serialized by the existing override path. When a
group declares `panel`, its primary click on any member toggles the existing
panel through the bar's current anchored callback. Scroll, secondary and
other configured gestures remain widget-owned.

The explicit group action takes precedence over a member's built-in primary
gesture. This is intentional: declaring `panel` is an explicit group-level
interaction decision, not a default.

## Compatibility and scope

- The fields are optional; configurations without them behave as before.
- Panel identifiers and contexts are passed as validated strings to the
  existing `PanelManager` route; this patch does not add a new Wayland layer.
- The existing click shield, focus, Escape, outside-click, monitor and
  fullscreen behavior remains owned by `PanelManager`.
- Native Settings 5.6 does not expose these new fields; they remain an
  advanced TOML/runtime experiment until an upstream-compatible editor path
  exists.
- Pointer acceptance is not claimed here: the current validation uses build,
  config, IPC and live rendering checks. Owner-led mouse/keyboard acceptance
  remains pending.

## Reproducible application

```sh
git checkout a5444b9a2c2bc7c1aed5c59298a268e45de14055
git apply patches/noctalia-v5.6/0001-per-group-capsule-thickness.patch
git apply patches/noctalia-v5.6/0002-bar-group-contextual-panel.patch
```

Patch ordering was checked against a clean upstream checkout. The build and
runtime remain outside this repository; only the two source patches and the
After Hours profile declaration are tracked here.
