# Product review — Noctalia Private Alpha

Use the historical roadmap as a record of experiments. Inspect the active
Noctalia profile and the session overlay before carrying a feature forward.

| Area | State in the Private Alpha | Next practical check |
|---|---|---|
| Workspace and window navigation | Integrated. Native workspaces and dock grouping, with After Hours gallery and exact window identity from patches 0003, 0005 and 0006. | Screen-reader semantics and larger lists across outputs. |
| Spatial overview | Pending. The native switcher and its thumbnail infrastructure are available. | Reuse the switcher for a workspace-organized view. Window geometry needs compositor data. |
| Launcher | Integrated. Native launcher through bar and dock, app search and launcher Settings. | First-run route to Files, terminal and help, including missing roles. |
| Shortcuts and help | Partial. Repository documentation and compositor bindings exist. | The historical in-shell Help surface has no equivalent guided route in this profile. |
| Bar, dock and favorites | Integrated. Viaduct composition and behavior modes own the presentation and native Settings owns favorites. | Very crowded dock, missing DesktopEntry and single-window edge cases. |
| Audio and media | Integrated native controls plus experimental Media Ribbon and Ambient Instrument. | Retest MPRIS and audio device selection with an isolated media source. |
| Notifications | Integrated by the Private Alpha session ownership switch. | Recheck notification actions, persistence and return to SwayNC outside the isolated product review. |
| Clipboard | Native provider available. The historical clipboard script and integration are separate. | Verify an explicit launcher route and session history policy before marking integrated. |
| Displays and scale | Available via Hyprland. The shell follows compositor outputs and native overrides. | Guided configuration and DPI/typography settings remain outside Studio. |
| Appearance | Integrated Studio for independent palette, wallpaper and bounded bar/dock presets. | User collections, per-output editing, crash recovery and neutral palette defaults. |
| Icons and fonts | Native icon resolution and distributed profile font choices. | Test a missing-entry identity and theme inheritance in a separate XDG tree. |
| Widgets | Native Settings/editor with the After Hours media widget and contextual visibility patch. | Test widget placement at logical sizes. Paper's preset calendar position clipped on narrow outputs. |
| Behavior profiles | Everyday, ambient and gaming are launch-time presentation policies. | Document effective-vs-persisted precedence per affected value. |
| GTK / Qt | Partial. A compositor appearance and terminal profile exist. | Cross-toolkit styling, font scaling and access to themes remain incomplete. |
| Gaming | Experimental. Per-output fullscreen behavior has nested checks. | Real games, VRR, GPU cost and lock/suspend are unqualified. |
| Install and recovery | Integrated via the isolated Private Alpha and retained official runtime, Quickshell and Waybar paths. | Clean-machine packaging and Quickshell/Qt alignment remain open. |

## Comparisons and changes

- [GNOME adaptiveness](https://developer.gnome.org/hig/guidelines/adaptive.html)
  treats available logical size as the constraint. Its
  [writing guidance](https://developer.gnome.org/hig/guidelines/writing-style.html)
  favors short actionable text. Studio uses one bounded viewport with separate,
  labeled views and a common action row. The same compact panel works on the
  tested portrait, fractional and landscape sizes.
- [KDE Global Theme](https://docs.kde.org/stable_kf6/en/plasma-workspace/kcontrol/lookandfeel/lookandfeel.pdf)
  exposes whether a theme contains layout. Studio's Review similarly presents
  the scope before applying, including which categories have a draft.
- [Dux 2.0](https://duxlabs.dev/blog/v2-0-release) records the rename and
  [DMS 2.1](https://duxlabs.dev/blog/v2-1-release) adds interface density
  and Classic style. The old AvengeMedia repository redirects to
  [duxlabs-dev/dux-shell](https://github.com/duxlabs-dev/dux-shell). Density
  is worth treating separately from color. A shared frame is a useful
  comparison for a continuous bar, but would add persistent chrome on the
  tested small display.
- [Caelestia](https://github.com/caelestia-dots/shell) splits the dashboard
  into navigable sections. [Illogical Impulse](https://ii.clsty.link/en/general/showcase/)
  demonstrates a workspace-scale view. The Studio section split and the
  existing dock gallery address narrower tasks. [Impasto](https://github.com/andreumassanet/impasto)
  places transient controls around a focal island. [Crom Fosc](https://github.com/iuer0/dotfiles)
  shows a shell coordinated through palettes. These are comparison references.
- [CachyOS Noctalia](https://github.com/CachyOS/cachyos-hypr-noctalia) is a
  reference for distributing a shell preset over the native compositor and
  configuration. Upstream [Noctalia 5.6](https://noctalia.dev/changelogs/v5.6.0)
  provides the panel, launcher and Settings infrastructure used here.
- DesktopEntry identity and icon theme lookup are separate. Compare the
  [Desktop Entry](https://specifications.freedesktop.org/desktop-entry/latest-single/)
  and [Icon Theme](https://specifications.freedesktop.org/icon-theme/latest/)
  specifications. The real Dolphin, Kate, Firefox and Alacritty clients
  showed distinct native icons and one grouped Alacritty item. The older
  synthetic blue icons cannot be diagnosed from the screenshot alone.
  Keep the system icon theme and its inheritance. A consistent symbolic
  interface family can be explored separately from application branding.

Historical screenshots show the nested Studio frame, tight footer, grouped
app tooltip, and terminal escape sequences. The current gallery retains the
thumbnail aspect ratio, which leaves side margins for portrait content.
The selection outline is still prominent. Escape and focus were retested in
the nested compositor. The historical terminal bytes cannot be attributed
from the image. The new browser fixture uses wrapping type and a viewport
meta tag. A highly subdivided layout can still leave the client too short
to display the title above the fold.
