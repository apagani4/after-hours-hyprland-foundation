# Visual language and everyday integration audit

## Scope

This audit follows the `bb26451` product review. The evidence was inspected at
full resolution from the persistent `product-review/bb26451` set before code
changes. The current intervention adds a real, small everyday route rather
than claiming that the existing bar, dock or STUDIO has reached artistic
acceptance.

## Evidence-based findings

- The empty Viaduct desktop is legible and coherent, but the bar is a uniform
  system strip and the dock is still a conventional launcher surface.
- With Firefox, Dolphin, Alacritty and Kate, application chrome remains
  readable and the desktop shell does not obscure the work. The shell still
  has less material and typographic character than the community references.
- The real window gallery is functional and its tooltip ownership is fixed,
  but it remains an experimental navigation surface rather than a polished
  overview.
- STUDIO's live preview and rollback are useful. Its former header could be
  read as if a staged selection were already applied; the current change makes
  `Applied` and `Draft` explicit.
- The evidence does not establish a final art direction. No palette,
  wallpaper, bar arrangement or plugin state is promoted to `Accepted`.

## Implemented response

The plugin is now version `0.6.0`. A labelled `Guide` entry and `guide_panel`
use real Noctalia and Hyprland routes for common actions. The five creative
profiles expose the guide and seed native audio, media and clipboard shortcuts
in Control Center. STUDIO adds a compact pending-change summary while keeping
Settings as the authority for persisted values.

This deliberately improves discoverability and state clarity without adding a
second Settings store, a polling daemon, a new launcher or a permanent global
theme writer. Application integration remains scoped to the existing session
GTK/Kitty profile; Qt and Firefox are not silently re-themed.

## Quality classification

| Area | Classification | Reason |
| --- | --- | --- |
| Field guide routes | Functional / Experimental | Fixed actions and native surfaces are implemented; human pointer and keyboard acceptance remains pending. |
| STUDIO applied/draft state | Functional | The state distinction is explicit; the broader composition remains experimental. |
| Bar and dock visual identity | Experimental | The review identifies real conventionality that this mission does not pretend to solve with labels. |
| Application integration | Functional / Experimental | GTK and Kitty are session-scoped; Qt, Firefox and icon-family selection remain bounded. |
| Artistic identity | Experimental | Owner approval is still required. |

## Relevant external guidance

The decision follows Noctalia's documented native routes for launcher, control
center, clipboard and media surfaces, and uses progressive task grouping rather
than reproducing those services. The relevant shell API and design references
are [Noctalia Control Center shortcuts](https://docs.noctalia.dev/noctalia/v5.6.0/control-center/shortcuts/),
[Noctalia surfaces IPC](https://docs.noctalia.dev/noctalia/v5.6.0/ipc/surfaces/),
[Noctalia plugin runtime API](https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/runtime-api/),
[KDE layout and navigation guidance](https://develop.kde.org/hig/layout_and_nav/),
and the [GNOME Human Interface Guidelines](https://developer.gnome.org/hig/).

## Remaining work

The next visual pass should refine the bar/dock composition and application
integration with full-resolution evidence, not add another permanent label.
The owner should perform a short physical walkthrough in the isolated alpha:
open the guide, launch a disposable app, open and dismiss Settings/STUDIO, and
verify focus restoration. A crash journal for interrupted STUDIO transactions
and a wider accessibility pass remain pending.

## Rollback

Use the isolated session's native backup/restore flow. Removing the guide
entries and restoring the previous plugin manifest returns the prior behavior;
the official Noctalia binary and the historical shell are not changed.
