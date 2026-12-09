# Night Assembly

Night Assembly is the next isolated visual/functional shell study. It is
designed to be launched for comparison without changing the active After
Hours shell or Hyprland configuration.

The current foundation uses one real fullscreen `Top` layer-shell surface per
monitor. The desktop, rail, dock and modal tools are separate logical regions
inside that surface. In the empty state an explicit `Region` mask leaves the
ordinary desktop click-through; modal scenarios take on-demand keyboard focus
and own the surface until Escape or an outside click closes them. This avoids
duplicating the heavy model/binding tree four times per monitor, but it is
still experimental.

It uses Quickshell's live models for:

- desktop entries and application icons;
- Hyprland workspaces and toplevel windows;
- MPRIS players;
- PipeWire's default audio sink.

It reads the existing schema-11 preferences file through
`NextPreferences.qml`. The adapter is read-only in this study: it does not
create a second store and does not replace the existing Apply/Cancel flow.
Favorites, dock visibility, background set, clock/workspace visibility and
reduced motion therefore come from the same user preferences as the older
shell.

The dock launches real desktop entries and returns to real windows when an
address is available. The launcher filters the live desktop-entry model. The
visual states are selected only for repeatable evidence capture; they do not
pretend that an absent player or window exists.

Run from the worktree root:

```sh
AFTER_HOURS_ASSET_ROOT="$PWD/assets" \
AFTER_HOURS_NEXT_SCENARIO=empty \
qs -n -d -p prototypes/reconstruction-next/next.qml
```

Scenarios: `empty`, `apps`, `launcher`, `controls`, `media`, `overview`.
Click the controls in the rail or use Escape to return to the desktop state.
Set `AFTER_HOURS_NEXT_MONITOR` to restrict the study to one monitor.

Hyprpaper remains the wallpaper owner. Set
`AFTER_HOURS_NEXT_PAINT_WALLPAPER=1` only for an isolated QML art study. There
is no production exclusive zone in this experiment; comparison runs do not
rearrange windows.

This is `Experimental`: the modal surfaces are real Quickshell regions, but
this is not the production shell and it still needs an owner-approved composition,
physical pointer/keyboard acceptance, complete application/window migration,
and a final non-blocking layer/input policy before it could replace the
active shell. Auto-hide/smart dock behavior and persistent Apply/Cancel
integration remain pending.
