# Night Assembly

Night Assembly is the next isolated visual/functional shell study. It is
designed to be launched for comparison without changing the active After
Hours shell or Hyprland configuration.

It uses Quickshell's live models for:

- desktop entries and application icons;
- Hyprland workspaces and toplevel windows;
- MPRIS players;
- PipeWire's default audio sink.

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

This is `Experimental`: the overlay is a real Quickshell surface, but it is
not the production shell and still needs an owner-approved composition,
physical pointer/keyboard acceptance and a proper non-blocking layer/input
policy before it could replace the active shell.
