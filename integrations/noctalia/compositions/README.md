# Composable After Hours layer

This directory records the portable composition contract used by STUDIO. It is
not a second Noctalia configuration store.

The live authority remains Noctalia's native `settings.toml`. STUDIO stages and
applies three independent decisions through Noctalia's validated IPC/config
boundary:

| Component | What it may change | What it must preserve |
| --- | --- | --- |
| Palette | `theme.mode`, `theme.source`, `theme.custom_palette` | wallpaper, bar, dock, widgets, favorites |
| Wallpaper | the selected output wallpaper paths | palette, bar, dock, widgets, favorites |
| Arrangement | a bounded visual subset of the first bar in `bar.order` and global dock | bar membership, modules, widgets, favorites, plugin settings and reserve/auto-hide policy |

An arrangement is intentionally not a complete profile. The current variants
are `quiet_top`, `side_rail` and `low_desk`. They only describe geometry and
material properties that can be applied without replacing the user's selected
modules or widget placement.

The panel prepares the inverse for each changed value before writing. A failed
sequence rolls back the successful prefix in reverse order. Undo is available
for the last change while the affected values still match. Discard clears the
draft. Review shows a wallpaper sample and layout diagram. A future export
format must preserve native Settings as the persistence authority.

The source of the runtime definitions is the allowlisted table in
`plugins/ambient-instrument/theme_picker_panel.luau`; this document is the
portable contract and review boundary. It deliberately does not contain
machine-specific monitor names, absolute paths or personal favourites.

Component status: **Functional / Experimental**. The first implementation is
not an accepted default and does not change login startup.

## Reusable desktop-widget layouts

The `Desktop tools → Widget compositions` surface is a separate, smaller
feature from STUDIO's appearance arrangements above. It uses four built-in
layouts (`Minimal`, `Everyday`, `Ambient`, `System`) and a private saved-layout
library. Noctalia's native `settings.toml` remains the only live settings
authority: the plugin reads it and applies an explicit allowlist through the
native IPC `config-set` command instead of writing TOML directly.

Only recognized clock, calendar, Ambient Instrument and System Atlas widget
instances can be changed. Apply may change `enabled`, `cx`, `cy`,
`placement_width` and `placement_height`; it never adds widgets or changes
`widget_order`, widget `settings`, output assignment, favorites, bar/dock
configuration or behavior modes. Add and place widgets with Noctalia's native
widget editor first. A layout whose preferred widget is absent only applies to
the recognized widgets that exist, and the panel reports the number affected.

Built-in and saved choices are drafts until Apply. The plugin writes a
transaction journal before changing native settings, exposes Undo for the
last successful layout, and retries interrupted rollback when the panel opens.
Rollback changes only values that still equal the recorded After Hours target;
later edits from Noctalia Settings or another tool are preserved. This is a
recoverable multi-setting transaction, not a claim that Noctalia IPC supports
atomic multi-key writes.

Saved and imported layouts use a versioned, bounded JSON format in the
plugin-private data directory. They store widget type, output role in the
current sorted logical-output layout, per-type index, normalized position and
visibility; connector names and widget contents are omitted. Import is an
explicit clipboard action with size, schema, type and coordinate validation.
The user library is limited to eight entries. A saved layout can therefore
map to different output connectors, but identical output-role ordering is
needed for the same spatial result. Preferences and this library survive a
Noctalia restart; neither one is included in portable appearance presets.

Status: **Functional / Experimental**. The isolated review validated the
Control Center route, draft/apply/undo, favorite and widget-setting
preservation, save/import, normalized geometry, restart persistence and
interrupted rollback with a later external edit. Pointer/keyboard acceptance
in the owner's everyday session and final artistic acceptance remain pending.
