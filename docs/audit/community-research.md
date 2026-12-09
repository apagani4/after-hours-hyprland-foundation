# Community research and creative exploration

Date: 2026-12-09

Status: research-backed product experiment; not a final art-direction approval

## Scope and method

This review complements the Product & Experience Rethink work at commit
`57d8918`. It does not install or execute third-party dotfiles. Public
repositories and documentation were inspected for concrete architecture,
interaction and distribution ideas. Reddit references were inspected for the
post text and available image metadata; the browsing tool did not provide a
reliable full-resolution visual/video review for every linked post, so no
unverified visual conclusions are presented as facts.

The owner-provided artistic direction was read in full. Its principles remain
the evaluation frame: composition before effects, materials with purpose,
meaningful motion, selection, coherence without homogeneity and honest
separation between real behaviour and visual studies.

## References inspected

### Shells and implementations

- [Caelestia shell](https://github.com/caelestia-dots/shell): the README
  documents a fluid/morphing shell, explicit IPC commands and a CMake-based
  build/install path. The useful lesson is a named command surface and an
  explicit lifecycle boundary; copying its morphing language would not give
  After Hours its own identity.
- [Illogical Impulse](https://github.com/end-4/dots-hyprland): describes the
  project as usability-first dotfiles whose practical center is a graphical
  shell. The repository also documents version-sensitive Hyprland support.
  The lesson is to treat the shell and user journeys as the product, while
  keeping compatibility constraints visible.
- [Impasto](https://github.com/andreumassanet/impasto): publicly describes a
  Quickshell shell with a dynamic island, desktop widgets, notes and tasks,
  with GPL-3.0 licensing and explicit acknowledgement of external palettes,
  icons and fonts. The lesson is contextual expansion from a source element,
  plus honest asset provenance. Its code and assets are not reused.
- [Noctalia](https://github.com/noctalia-dev/noctalia) and its [desktop widget
  documentation](https://docs.noctalia.dev/noctalia/desktop/widgets/): the
  documentation verifies declarative widgets, per-output matching and an edit
  mode with selection, lasso, move, resize, rotate, snapping, copy/paste and
  removal. This is the strongest evidence for a future constrained editor,
  but it is more complexity than the current After Hours schema should absorb
  immediately.
- [CachyOS Hypr/Noctalia settings](https://github.com/CachyOS/cachyos-hypr-noctalia):
  shows a distro integration model with declared dependencies, UWSM, Qt
  appearance tooling and user-specific monitor configuration. It is useful as
  a distribution boundary study, not as a source to install or copy.
- [HyDE](https://github.com/HyDE-Project/HyDE), [Cove](https://github.com/cvsqwe/cove)
  and [MosaicOS](https://github.com/amendoa657/mosaicOS) were inspected as
  broader examples of curated environments and ecosystem thinking. They
  reinforce that a complete experience includes configuration, applications,
  tools and distribution, not only a panel.

### Community posts

The linked CachyOS Reddit posts expose recurring community concerns and
possibilities: people value visible customization, live or animated artwork,
widgets, KDE's editor and a clear route from a default system to a personal
environment. Some posts explicitly discuss animated wallpapers, built-in
widgets or icon/theme discovery. The posts are inspiration and anecdotal
evidence, not requirements or proof of a particular implementation quality:

- [CachyOS Hyprland](https://www.reddit.com/r/cachyos/comments/1kwio7q/cachy_os_hyprland/)
- [Plasma customizability](https://www.reddit.com/r/cachyos/comments/1mage0q/impressed_by_how_customizable_plasma_is/)
- [CachyOS desktop customization](https://www.reddit.com/r/cachyos/comments/1reqqff/cachyos_desktop_customisation/)
- [CachyOS customization](https://www.reddit.com/r/cachyos/comments/1wot2iy/absoutely_loving_cachyos_the_customization/)
- [KDE customization](https://www.reddit.com/r/cachyos/comments/1rs6wtq/heres_my_kde_customization/)
- [First KDE customization](https://www.reddit.com/r/cachyos/comments/1qvqc7c/my_first_kde_customizition/)
- [Personal CachyOS customization](https://www.reddit.com/r/cachyos/comments/1sh864u/sharing_my_personal_cachyos_customization/)
- [CachyOS forum discussion](https://discuss.cachyos.org/t/want-to-customize-kde-on-cachyos-to-look-like-garuda-mokka/19263)
- [Thank you CachyOS](https://www.reddit.com/r/cachyos/comments/1ufvaym/thank_you_cachyos/)
- [New Linux customization ideas](https://www.reddit.com/r/cachyos/comments/1w8zx4c/any_ricingcustomization_ideas_im_new_to_linux_and/)

## Opportunities and decisions

| Opportunity | Benefit | Cost/risk | Decision |
|---|---|---|---|
| Free-form desktop editor | Strong personalization and visible ownership | Geometry persistence, monitor matching, focus and recovery complexity | Defer; first validate a stable composition |
| Contextual expansion from a source element | Reduces the number of unrelated panels | Requires careful layer/input ownership | Implement inline media controls and direct field actions |
| Declarative widget catalog | Portable composition and future STUDIO editor | Schema and migration complexity | Prepare as a later normalized model, not a plugin system |
| More animated environment | Stronger atmosphere | Permanent GPU/CPU cost and fullscreen risk | Prefer offline-rendered static art; test motion only under explicit preference |
| New shell/framework | Potentially faster feature breadth | Migration, duplicate services, Qt/runtime risk | Reject for this mission; Quickshell remains justified |

## Implemented experiment

`LivingCanvas.qml` is now an optional replacement for `LivingField.qml` on
empty, non-fullscreen workspaces. It has no exclusive zone and uses the
existing Quickshell process and models.

- `orbit` arranges actual favorite DesktopEntries around a workspace mark.
- `editorial` uses a different hierarchy for clock, date, workspace state and
  the application index.
- SEARCH, TERMINAL, FILES and GUIDE remain direct actions.
- A real MPRIS player, when present, appears as an inline current-signal
  instrument with capability-gated previous/play/next controls.
- STUDIO exposes enable/disable and composition selection through the existing
  staged preference flow.
- Schema 9 validates and migrates `canvasEnabled` and `canvasLayout` without
  adding arbitrary commands, hardware IDs or absolute paths.
- `LivingField.qml` remains the fallback when the canvas is disabled.

## Visual conclusion

`orbit` produces the stronger first-use journey because the application
choices are visible as direct destinations rather than a second list. It also
relates to the shelf without duplicating open-window state. `editorial` has a
stronger temporal composition and may be useful for a gallery-like profile,
but it leaves more of the desktop empty and makes its action hierarchy less
immediate. Neither is approved as the definitive After Hours identity.

The experiment is intentionally not a collection of decorative cards. The
center, application nodes, direct actions and media instrument have different
roles and disappear when the workspace becomes useful for application work.

## Verified local state

- Hyprland 0.57.2 and Quickshell 0.3.2 loaded the new component.
- Preferences migrated from schema 8 to schema 9 and were restored to the
  `orbit` default after comparison.
- The shell log reported `Configuration Loaded`; no new QML error appeared.
- `hyprctl configerrors` remained empty.
- The repository hygiene test, shell syntax checks, JSON validation and
  `git diff --check` passed.
- The corrected `scripts/shell-mode.sh stop` selected and killed only the
  repo-backed After Hours instance rather than relying on Quickshell's missing
  default configuration.
- Safe full-resolution captures were created for orbit, editorial and STUDIO.

## Pending validation

- No MPRIS player was active during this session, so the inline media state was
  not claimed as playback-tested.
- `ydotool` and `wtype` are not installed; physical pointer activation,
  hover, press-and-hold and keyboard focus still require owner-led testing.
- No game, hotplug event, alternate scale or single-monitor session was used.
- No free-form editor or persistent widget positions were implemented.
- The Quickshell/Qt 6.12.0 vs 6.12.1 build/runtime warning remains open.
