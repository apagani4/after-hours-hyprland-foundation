# ADR 0016 — Product and experience rethink

Status: accepted as a reversible direction for the next iteration

Date: 2026-12-09

## Context

After thirteen phases, After Hours has a substantial Quickshell shell, but its
visible value has not grown in proportion to its internal infrastructure. The
main product problem is not a missing panel: everyday actions are difficult to
discover, running applications are not sufficiently visible, and the shell is
experienced as a sequence of rectangular surfaces rather than as one desktop.

The owner also needs a comfortable path for a first-time Hyprland user while
retaining keyboard-driven workflows, tiling and multi-monitor use. A gaming
scenario is important, but it is a representative scenario rather than a
hardware-specific contract.

## Research

The comparison covered the following publicly documented approaches:

- [Noctalia](https://github.com/noctalia-dev/noctalia) demonstrates a broad
  shell product with bar, dock, launcher, control center, notifications,
  wallpaper, lock, session, clipboard and IPC. Its breadth is a useful product
  reference, but adopting it would replace rather than evolve the current
  shell.
- [DankMaterialShell / Dux](https://github.com/duxlabs-dev/dux-shell) shows a
  large Quickshell-plus-service architecture with optional helpers and a GUI
  configuration model. Its dependency and visual system would be a second
  product to maintain.
- [Crom Fosc](https://github.com/iuer0/dotfiles) demonstrates the desired level
  of integration, contextual panels, task/help surfaces and distribution
  ambition. It is a reference for depth only; its code, identity and
  compositions are not reused.
- [GNOME Shell](https://help.gnome.org/gnome-help/shell-overview.html),
  [KDE Plasma](https://docs.kde.org/stable5/en/plasma-desktop/plasma-desktop/plasma-desktop.pdf)
  and [COSMIC](https://system76.com/cosmic) all make application discovery,
  running-app access, workspaces, search and settings discoverable as desktop
  concepts instead of requiring a keybinding list.
- [Quickshell's Hyprland module](https://quickshell.org/docs/v0.3.2/types/Quickshell.Hyprland/Hyprland/)
  and [desktop-entry model](https://quickshell.org/docs/v0.3.2/types/Quickshell/DesktopEntries/)
  provide the live compositor and application data needed for this direction.

## Alternatives considered

### Keep the current shell and add more panels

Rejected as the primary product method. It preserves code but reinforces the
problem: each new capability becomes another independent rectangle.

### Migrate to Noctalia or Dux

Rejected for now. Both are credible, mature reference products with more
integrated surfaces, but migration would discard working services and move the
project's identity and maintenance boundary to an external shell. Their
capabilities should continue to inform product research, not determine After
Hours' visual language.

### Move to AGS/Astal, Eww or a low-level custom shell

Rejected for this iteration. AGS/Astal offers a different JavaScript/GJS
ecosystem, Eww is useful for independent widgets but adds another declarative
system, and a low-level shell would multiply maintenance and accessibility
work. None solves the current discoverability problem by itself.

### Adopt a separate dock/taskbar daemon

Rejected for now. A second resident service would duplicate toplevel state and
make lifecycle, focus and multi-monitor behaviour harder to reason about. The
first experiment belongs in the existing Quickshell shell and can be extracted
later only if measurements or API boundaries justify it.

### Keep Quickshell and change the unit of design to user journeys

Selected. Quickshell already provides reactive Hyprland toplevels, workspaces,
desktop entries and layer-shell surfaces in the installed architecture. The
next unit of work is therefore a complete journey: discover, open, return to,
move through and close applications. Panels remain implementation details of
that journey.

## Decision

For this product-rethink iteration:

1. Keep Quickshell as the primary shell, Lua Hyprland configuration as the
   compositor integration, and Waybar as the recovery path.
2. Add `WindowRibbon` to the existing bar. It is populated from real Hyprland
   workspaces and toplevels, is empty when there is no work on the monitor,
   activates real windows, and never pretends that Hyprland provides
   minimisation or task grouping.
3. Add `CommandField`, a focused-monitor field guide that explains and invokes
   the first everyday actions. It is a discoverability surface, not a settings
   dashboard or a permanent widget layer.
4. Add a fixed `after-hours-action` bridge. It first targets the active
   Quickshell process by PID, then the installed XDG Quickshell path, and finally
   uses a narrowly defined fallback. It does not evaluate arbitrary commands.
5. Add familiar, reversible bindings to the portable baseline and the live
   host after a timestamped backup: `Alt+F4` graceful close, `Alt+Tab`
   cycling, `Super+Space` launcher, `Super+F1` field guide, `Super+Tab` Atlas,
   and `Super+F` fullscreen. Existing bindings remain in place.
6. Reframe future phases around journeys: first use, daily work, media,
   gaming/multi-monitor, customization and recovery. A surface is successful
   only when it improves a journey with real state and measured interaction.

No framework, package, compositor, GPU, kernel, login method, or security
setting was changed for this decision.

## Trade-offs and limitations

- The ribbon currently shows a bounded set of windows and does not provide
  grouping, minimisation or a full dock. Those behaviours require a separate
  design and compositor capability review.
- The field guide is an overlay on the focused monitor and does not yet teach
  every action or expose a graphical shortcut editor.
- Pointer and keyboard interaction must still receive an owner-led manual
  pass; IPC and binding registration are not substitutes for that pass.
- The live Quickshell package still reports the known Qt build/runtime
  mismatch. This iteration does not claim production stability or solve it.
- The personal host configuration retains the pre-existing screenshot versus
  special-workspace `Super+Shift+S` conflict. It was not silently rewritten.

## Reversal

The repository changes are reversible with Git. The live Lua file was backed up
before the additive bindings were applied. The shell can be stopped with the
existing `scripts/shell-mode.sh stop`, and Waybar remains available through
`scripts/shell-mode.sh waybar`. The optional helper installation has timestamped
XDG backups created by `scripts/install.sh`; use the matching rollback command
after inspecting the backup rather than deleting files manually.

