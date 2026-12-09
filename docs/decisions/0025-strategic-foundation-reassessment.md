# ADR 0025 — Evaluate a mature shell as a reversible After Hours foundation

Date: 2026-12-09

Status: Accepted for experimental evaluation; not approved for live-session
promotion.

## Context

Night Assembly and the earlier Quickshell generations provide real services
and correct Wayland integration, but their visual result still falls below the
quality target. Continuing to recreate every bar, dock, panel and settings
surface has a high opportunity cost: it consumes the time that should go to
composition, material, interaction and refinement.

Noctalia is now a native Wayland/OpenGL ES shell rather than a QtQuick shell.
The current upstream architecture has explicit service, surface, bar, dock,
desktop-widget, settings and plugin boundaries. The CachyOS repositories offer
an official MIT package, but it is not installed on the host and the configured
package is behind upstream.

## Alternatives

### A — Continue our Quickshell implementation

Keeps the strongest ownership of the code and existing After Hours services.
It also keeps the Qt 6.12.0 build/runtime 6.12.1 warning and requires us to
finish mature desktop primitives ourselves. The visual debt is real, not only
an architectural concern.

### B — Configure Noctalia without changing its source

Provides a mature integrated shell quickly, with bars, dock, launcher, panels,
desktop widgets, OSD, notification, clipboard, theming and settings already
present. It limits After Hours to configuration, palette, app templates and
plugins, so it is a useful first migration boundary but not sufficient for
all differentiated behaviour.

### C — Derive Noctalia deeply

Offers more control than B but creates an ongoing fork, upstream merge cost
and a larger licensing/distribution obligation. It is premature before a
configuration-only evaluation proves that the runtime is a good foundation.

### D — Reuse selected components in our Quickshell architecture

Could preserve our process model, but Noctalia's native C++/Wayland surfaces
are not drop-in QML components. Mixing notification, tray or panel hosts would
create ownership conflicts and duplicate services.

## Decision

Select **B as the first practical evaluation**, with a deliberate path toward
C only if a real owner review identifies a missing capability that cannot be
provided through Noctalia configuration, its documented plugins or a small
original integration.

The branch adds a one-way adapter from the existing schema-11 JSON preference
file to a Noctalia TOML profile and an original After Hours palette. This keeps
STUDIO authoritative and avoids a second preference database. The generated
profile disables wallpaper and notification ownership during staged review so
it cannot silently conflict with Hyprpaper or SwayNC. A future live migration
must choose one owner for each service and retain Waybar recovery.

Noctalia is not installed, launched, or enabled by this change. Its CachyOS
package was downloaded and inspected in a temporary directory; only its
`--version`, `--help`, and config-validation command are considered safe
non-session checks. A full live evaluation requires explicit package-install
authorization and a reversible service cutover.

The subsequent graphical study is kept as a disposable native overlay rather
than a live promotion. It uses accordion bar groups, dock sizing,
control-center shortcuts and desktop widgets, while leaving the adapter as a
one-way seed and Noctalia's native settings as the authority during that
isolated run.

## Consequences

Positive:

- More development time can go to After Hours composition and original art.
- The shell already has mature bar, dock, launcher, control-center, OSD,
  notification, desktop-widget and settings paths.
- The native runtime removes this project's specific Qt/Quickshell warning
  from the candidate base.
- The palette and adapter remain portable, inspectable and reversible.

Costs and risks:

- Noctalia's UI language and MIT runtime are not After Hours identity by
  themselves; configuration alone may still be insufficient artistically.
- The existing Quickshell services are not directly reusable inside Noctalia.
- Noctalia owns session-wide notification and tray names on a non-Plasma
  session, so it cannot be run alongside SwayNC or another tray host.
- The CachyOS package available locally is 5.6.0-2.1 while upstream is 5.7.0;
  package/repository alignment must be resolved before a production choice.
- No gaming, VRR, GPU or fullscreen improvement is claimed.

## Reversal

Delete or leave the experimental worktree and branch; the main shell,
`experiment/reconstruction-source`, and `experiment/reconstruction-next`
remain unchanged. Do not copy the generated profile into the live XDG config
directory. If a future test is authorized, stop the test process and restore
the previous shell-mode/Waybar path before ending the session.
