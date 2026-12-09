# Desktop Experience — Application Management audit

Date: 2026-12-09

## Starting point

The starting commit was `beb9d4f`. It had a working Quickshell shell, a real
window ribbon and FIELD GUIDE, but the ribbon disappeared on empty workspaces,
had no favorites, no grouping, no context actions and no graphical path to
close or move a window. The known Qt/Quickshell warning remained:
Quickshell `0.3.2-1.1` was built against Qt `6.12.0` while the runtime is
`6.12.1`.

The live session remained Hyprland `0.57.2` with two monitors. No compositor,
GPU, kernel, login manager, SSH or security setting was changed.

## Research used for this concrete decision

- [Quickshell DesktopEntries v0.3.2](https://quickshell.org/docs/v0.3.2/types/Quickshell/DesktopEntries/)
  provides `byId`, `heuristicLookup` and real `DesktopEntry.execute()`.
- [Quickshell Region v0.3.2](https://quickshell.org/docs/v0.3.2/types/Quickshell/Region/)
  provides a mask for limiting input to shaped regions.
- [Quickshell PanelWindow v0.3.2](https://quickshell.org/docs/v0.3.2/types/Quickshell/PanelWindow/)
  documents non-exclusive layer surfaces and the focus/input trade-off.
- [Hyprland dispatchers](https://wiki.hypr.land/0.57.0/configuring/core/dispatchers/)
  document close, focus, fullscreen and move actions; the installed Lua
  bindings were used for address-targeted operations.
- [Noctalia](https://github.com/noctalia-dev/noctalia), [Dux](https://github.com/duxlabs-dev/dux-shell),
  [GNOME Shell](https://help.gnome.org/gnome-help/shell-overview.html) and
  [COSMIC](https://system76.com/cosmic) were used as product references for
  discoverable application access, not as implementation sources or visual
  templates.

## Implemented

### ApplicationDeck

`components/quickshell/ApplicationDeck.qml` is instantiated once per screen.
It builds groups from real `Hyprland.workspaces.values` and
`workspace.toplevels.values`, then resolves favorites through
`DesktopEntries.byId`, `heuristicLookup` and a bounded normalized fallback.

The shelf remains visible on an empty workspace and has direct entry points for
search and the field guide. Favorite clicks execute the real desktop entry;
open groups activate a verified real toplevel. Right-click and press-and-hold
open a context menu with focus, new instance, graceful close, float/tile,
fullscreen, workspace move and monitor move.

All window actions verify the `0x...` address against the current Hyprland
model before dispatching. The deck does not provide a fake minimisation state.

### LivingField and FieldBar

The empty field now exposes four small direct actions: SEARCH, TERMINAL, FILES
and GUIDE. The top bar exposes the guide graphically and the old WindowRibbon
is retained only when the dock is disabled, so the two surfaces do not repeat
the same open-window information by default.

### Preferences and STUDIO

Schema 8 adds:

```json
"desktop": {
  "dockEnabled": true,
  "dockAutoHide": false,
  "dockShowOpenWindows": true,
  "dockFavorites": ["kitty", "dolphin", "firefox"]
}
```

The list accepts at most eight validated strings, rejects arbitrary command
content by construction, migrates older preferences and stays in portable
profiles. STUDIO stages the dock visibility, auto-hide, open-window visibility
and discovered desktop-entry favorites with Apply/Cancel/Reset semantics.

## Validation

### Real state and lifecycle

- Restarted the real repo-backed Quickshell process repeatedly after each QML
  correction. It loaded with `Configuration Loaded` and no QML `ERROR`.
- Confirmed one Quickshell instance remained active.
- Confirmed schema 7 preferences migrated to schema 8 and a timestamped local
  backup existed before the migration.
- Opened an actual KDE Dolphin window and a synthetic Kitty window titled
  `After Hours Demo Terminal`; moved both to workspace 2 on the secondary
  monitor; the shelf reflected them and the menu displayed their real title
  state.
- Used an IPC-only validation hook to open and capture the real context menu;
  this is not presented as a substitute for a human right-click.
- Toggled the synthetic Kitty window to fullscreen and back. The shelf
  disappeared on that monitor while fullscreen was active and returned after
  restoration.
- Closed the synthetic windows and returned the session to its original
  workspace. Existing owner windows were not closed or modified.

### Static and compositor checks

- `bash -n scripts/*.sh`: passed.
- `jq empty config/personal/preferences.example.json`: passed.
- `git diff --check`: passed.
- `hyprctl configerrors`: remained empty after the work.
- Existing Hyprland bind and monitor checks remain valid; no new live bind was
  installed in this mission.
- `qs --version`: `0.3.2-1.1`.
- The compatibility check still exits non-zero with the known Qt mismatch.

### Pointer and keyboard boundary

The environment has no `ydotool` or `wtype`, so this session did not inject a
Wayland pointer click. The QML surface contains real MouseAreas, right-click
and press-and-hold handlers, and a masked input region; the owner still needs
to perform the physical acceptance pass described below.

## Recommended owner walkthrough

1. On an empty workspace, click SEARCH, TERMINAL, FILES and GUIDE; check that
   each action has the expected focus and that the guide teaches its shortcut.
2. Launch Kitty and Dolphin from the shelf. Click each open group to return to
   it. Right-click or press-and-hold one group and test CLOSE on a disposable
   demo window.
3. Use the context menu to move a disposable window to another workspace and
   monitor, then activate it from the destination shelf.
4. Toggle fullscreen on a disposable application and verify that only that
   monitor loses the shelf while the other monitor remains usable.
5. Open STUDIO → DESK, change a dock option or favorite, test Cancel, then
   Apply and restart the shell. Confirm an unavailable favorite is simply
   omitted on another machine.

## Reversal and limitations

The repository start tag is `phase-desktop-experience-start-beb9d4f`. The live
preference backup is outside the repository in the timestamped backup created
before schema migration. Stop Quickshell and use Waybar as recovery. The
known Qt mismatch remains unresolved; no administrative package action was
taken. The deck is deliberately not a replacement for a full desktop shell,
and the human pointer walkthrough is still required before calling the
journey fully accepted.
