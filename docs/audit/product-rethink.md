# Product & Experience Rethink audit

Date: 2026-12-09

## Starting point

The audit started from local commit `b2a946c` (`Integrate session-scoped
application appearance`). A local tag named `phase-product-rethink-start-b2a946c`
preserves that state. The repository was clean at the start. The external
artistic direction was read in full from its owner-provided reference and was
used as guidance, not replaced by a visual summary.

The live session remained on Hyprland with the existing UWSM/login path. No
system packages, Qt versions, GPU configuration, kernels, login manager,
security configuration or other operating systems were changed.

## Critical findings

The previous implementation had substantial services and surfaces, but its
first-use story was weak:

- Terminal opening existed, but its graceful close path was not presented as a
  familiar daily action.
- File-manager opening existed, but discovery depended on knowing a binding.
- Launcher, Atlas and settings existed, but the shell did not clearly expose
  the relationship between open applications and the desktop.
- There was no visible running-window affordance in the bar.
- The existing personal configuration had no Alt+Tab, Alt+F4, fullscreen or
  help binding, and it contained a pre-existing duplicate `Super+Shift+S`
  assignment for capture and special-workspace movement.
- The project's many surfaces encouraged a panel-by-panel mental model. The
  product needs to be evaluated as journeys, not as the number of QML files.

These are usability and product-architecture findings, not evidence that the
existing audio, media, preferences, Atlas, session or application-profile
services should be discarded.

## External comparison

Noctalia and Dux show that a Wayland shell can integrate launcher, dock,
notifications, control, wallpaper, session and configuration as one product.
GNOME and KDE make running applications, search, favorites, workspaces and
settings discoverable without requiring users to memorize compositor keys.
COSMIC demonstrates a modular desktop product with integrated tiling, panels,
app library, shortcuts and theming. Crom Fosc is a useful ambition reference
because its shell exposes task/help/settings, screen selection and session
functions as related experiences. These references informed the product model;
no code, resources or visual identity were copied.

## Architecture review

Quickshell remains appropriate for the next iteration because the installed
version already exposes the live Hyprland/workspace/toplevel graph and desktop
entries, while the repository has working MPRIS, PipeWire, preferences, Atlas,
Waybar fallback and rollback infrastructure. The current shortfall is mainly
representation and product sequencing, not proof of a structural Quickshell
ceiling.

The architecture is therefore retained but the unit of design changes:

```text
user journey
  -> direct action or discoverability affordance
  -> real compositor/application state
  -> reversible feedback and next action
  -> measured use in a complete scenario
```

Noctalia/Dux/AGS/Astal/Eww remain research references. Installing one for
comparison was not justified because it would add dependencies without
answering the immediate discoverability problem.

## Implemented improvement

### WindowRibbon

`components/quickshell/WindowRibbon.qml` is inserted into the existing
`FieldBar`. It derives its items from real Hyprland workspace and toplevel
models, filters them by monitor, shows application identity and title, marks
the active window, and activates the real toplevel after validating its
address. It is hidden when no window is present and caps its visual width so it
cannot consume the whole bar.

### CommandField

`components/quickshell/CommandField.qml` is a full-screen, opaque,
focused-monitor field guide. It explains the first daily moves and invokes
existing shell actions for terminal, files, launcher, Atlas and session lock;
close, switch, fullscreen and help are represented as real compositor actions.
It is intentionally not a fake settings panel and does not terminate
processes.

### Action bridge and bindings

`scripts/desktop-action.sh` is installed as `after-hours-action` by the
existing idempotent installer. It targets the active Quickshell process when
available, then the installed XDG shell path, and uses only fixed fallbacks.
The portable Lua baseline and the backed-up live configuration add familiar
aliases for close, switch, search, help, Atlas and fullscreen while retaining
the existing bindings.

## Evidence and real tests

The following checks were run:

- `luac -p config/hypr/hyprland.lua` and the live Lua file: passed.
- `bash -n scripts/desktop-action.sh scripts/install.sh`: passed.
- `scripts/install.sh --dry-run --tools`: passed.
- `scripts/install.sh --tools`: applied with an XDG backup; it did not replace
  the live Hyprland configuration or enable session services.
- `hyprctl reload`: completed, and `hyprctl configerrors` was empty.
- `hyprctl binds -j`: confirmed the new binding registrations.
- The running Quickshell process loaded the new QML without a QML load error;
  its real IPC target exposed `toggleHelp`, `toggleAtlas` and
  `closeOverlays`.
- The helper opened and closed the real field guide and Atlas through IPC.
- Real full-resolution DP-1 captures were generated and visually inspected:
  `desktop-ribbon-dp1.png`, `field-guide-dp1-final.png`,
  `launcher-dp1.png`, `atlas-dp1.png`, plus additional field-guide and
  launcher captures made during state checks. The evidence was kept outside
  Git.
- A second-monitor capture containing private application content was moved
  out of the evidence directory and was not selected or documented as a
  shareable result.

The owner still needs to perform the physical keyboard/pointer pass. In
particular, Alt+F4 should be tested on a disposable application, Alt+Tab on
two safe windows, Super+Space search and Super+Tab Atlas with a pointer, and
Super+F should be tested only where fullscreen is safe. Those tests are not
claimed as completed by IPC registration.

## Runtime limitations

- The installed Quickshell `0.3.2` package still reports a Qt `6.12.0` build
  with a `6.12.1` runtime. No downgrade, partial update or replacement was
  performed.
- The ribbon is a first taskbar study, not a full dock: no grouping,
  minimisation, pinned favourites, context menu or drag-to-monitor action was
  added.
- The field guide does not yet replace a graphical shortcut editor.
- The existing personal `Super+Shift+S` conflict remains for owner review.
- The validation did not benchmark gaming, VRR, GPU/VRAM attribution or
  fullscreen latency. No performance claim is made.
- Existing terminal content was visible in the ordinary desktop capture, so
  it is not selected as director-facing evidence. The opaque field guide and
  launcher/Atlas captures are the useful visual studies, but local files must
  still be reviewed before sharing.

## Next product direction

The next work should be organized around a small number of complete scenarios:

1. First five minutes: discover help, launch terminal/files/applications, and
   close or switch windows without prior Hyprland knowledge.
2. Daily work: see open applications, return to them, move between monitors
   and workspaces, and access audio/notifications without a panel maze.
3. Gaming: keep shell activity low, preserve fullscreen/VRR policy, silence or
   defer attention surfaces, and recover cleanly after the game exits.
4. Personalization: modify a bounded set of preferences, preview it, cancel
   it, apply it, and restore it without editing code.
5. Recovery: switch to Waybar, restore backups and explain the Qt/package
   limitation honestly.

Each scenario should have a prototype, real interaction checklist, visual
review, long-enough resource sample and owner feedback before more surfaces
are added.

