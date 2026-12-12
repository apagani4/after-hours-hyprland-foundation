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
| Arrangement | a bounded visual subset of the active bar and global dock | bar membership, modules, widgets, favorites and plugin settings |

An arrangement is intentionally not a complete profile. The current variants
are `quiet_top`, `side_rail` and `low_desk`. They only describe geometry and
material properties that can be applied without replacing the user's selected
modules or widget placement.

The panel keeps a full pre-apply snapshot of appearance and arrangement. A
failed sequence restores that snapshot through the same validated native
actions. The successful last change can also be undone from STUDIO. A future
export format may add user-owned compositions, but it must preserve this
separation rather than serialising a hidden second authority.

The source of the runtime definitions is the allowlisted table in
`plugins/ambient-instrument/theme_picker_panel.luau`; this document is the
portable contract and review boundary. It deliberately does not contain
machine-specific monitor names, absolute paths or personal favourites.

Component status: **Functional / Experimental**. The first implementation is
not an accepted default and does not change login startup.
