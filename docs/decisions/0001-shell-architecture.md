# ADR 0001: desktop-shell architecture

**Status:** provisional recommendation — Quickshell as the future primary
shell, with small independent utilities where they remain simpler.

## Context

After Hours needs an expressive, multi-monitor shell with animation, audio,
notifications, media, portals, and future control surfaces. It must remain
portable across Arch/CachyOS and avoid unnecessary always-on services.

## Evidence reviewed

- Hyprland 0.57.2 Lua configuration and monitor/workspace APIs.
- Quickshell documentation: QML/QtQuick, hot reload, Wayland/Hyprland,
  PipeWire, MPRIS, portals-related desktop capabilities, and PAM support.
- AGS v3 documentation: TypeScript/JSX, Astal/Gnim, GTK CSS, bundling, and
  its source-build/AUR installation path.
- Waybar source/documentation: mature independent bar with Hyprland modules,
  GTK layer-shell, and the package already installed locally.
- Eww documentation: Rust daemon, Yuck/CSS, independent of the compositor,
  and normally source-built on Wayland.
- The reference dotfiles were studied for modularity, distribution and
  feature breadth only; no code or identity is copied.

## Comparison

| Option | Strengths | Costs / risks | Fit |
| --- | --- | --- | --- |
| Quickshell + QML | Highest visual freedom; native QtQuick animation; hot reload; direct integrations; natural multi-monitor model | More programming than a bar; Qt/QML dependency surface; API evolution must be pinned and tested | Best primary candidate |
| AGS v3 + Astal + Gnim | TypeScript/JSX, CSS, strong service libraries, bundling | Not in current official package set; AUR/source dependencies; GTK/GJS/Astal stack; migration/API churn | Promising fallback, prototype later |
| Waybar + utilities | Installed, documented, low-risk, low idle complexity, easy distribution | Bar-oriented model; custom animated surfaces require external apps/scripts; weaker single-shell cohesion | Excellent bootstrap/fallback |
| Eww | Compositor-independent, flexible CSS/Yuck widgets | Rust build/toolchain, separate daemon, less integrated desktop model, more glue for Hyprland state | Useful for isolated widgets, not primary |
| Low-level custom shell | Maximum control | Large maintenance/security/accessibility burden; no justification yet | Reference only |
| Hybrid | Keeps simple services independent while concentrating art in one shell | More processes and integration boundaries | Likely final shape: Quickshell + system utilities |

No credible comparative idle/animation numbers were available from this audit;
they must be measured with a defined protocol before performance claims.

## Decision

Use Quickshell as the architecture to prototype first, without installing it
in this phase. Keep Waybar as the supported fallback and diagnostic surface.
Use independent utilities for screenshots, lock, notifications, portals,
clipboard, audio and media where a shell does not add value. Keep UWSM as the
session manager because it is already active and provides systemd lifecycle,
environment propagation and clean shutdown.

## Consequences

The future shell will need a pinned Quickshell version, a minimal dependency
manifest, per-monitor component lifecycle, accessibility review, and a
fallback mode that does not prevent login. A Quickshell prototype must be
benchmarked against the Waybar prototype before adoption.

## Sources

- https://quickshell.org/about/
- https://aylur.github.io/ags/
- https://aylur.github.io/ags/guide/install.html
- https://github.com/Alexays/Waybar
- https://github.com/elkowar/eww
- https://github.com/Vladimir-csp/uwsm
- https://wiki.hypr.land/0.57.0/configuring/core/monitors/
