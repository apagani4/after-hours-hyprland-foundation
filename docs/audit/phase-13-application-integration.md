# Phase 13 — Application integration audit

## Initial state

The repository started clean at local commit `bb91772`. A reversible Git tag
`phase-13-start-bb91772` was created before implementation. The live shell was
Quickshell 0.3.2 from CachyOS, Hyprland was 0.57.2, Kitty was 0.51.1, GTK 3/4
and libadwaita were installed, Dolphin/Nautilus/Firefox were available, and
`qt6ct`, `qt5ct`, Kvantum, Thunar and Chromium were not available as commands.

The live user GTK files used Breeze settings and the live GSettings values were
not modified. No browser profile, file-manager state, credentials or other
private application data was inspected or changed.

## Objective and decision

The phase adds a small schema-7 `integration.applicationTheme` preference and
generates a Hyprland-only UWSM environment file plus a palette-aware Kitty
include. Global GTK/GSettings files and Qt platform themes are intentionally
left alone. The bridge is implemented by `scripts/application-profile.sh`.

It validates an allow-list, supports `status`, `check`, `dry-run`,
`apply`/`render` and `rollback`, writes atomically, records backups, and
refuses to amend an unrecognised Kitty configuration. STUDIO stages the
preference with its normal Apply/Cancel/Reset path; Preferences invokes the
renderer only after an atomic save.

## Inventory and limitations

GTK 3/4 and libadwaita provide separate style boundaries. A GTK theme can be
selected for the Hyprland environment, but libadwaita applications retain
application-controlled styling and accent decisions. Qt platform themes are
not altered because no tested qt6ct/Kvantum installation exists and forcing a
Fusion/Kvantum style would reduce KDE integration rather than improve it.

Dolphin is a Qt/KDE application and remains native. Firefox keeps its existing
profile and internal chrome. SwayNC continues using its own scoped profile.
Icons and cursors remain system-provided; the generated cursor size follows
the existing compositor baseline, while a future icon/cursor selector needs a
separate capability and licensing decision.

## Real tests

- `bash -n` passed for the new and modified shell scripts.
- `jq empty` passed for the schema-7 example.
- `application-profile.sh check` passed against the live preferences.
- `application-profile.sh dry-run` emitted a fixed GTK/Kitty profile without
  modifying the live session.
- Isolated XDG apply/rollback passed, including absent-file markers and atomic
  generated targets.
- `scripts/install.sh --dry-run --desktop --tools` passed.
- `pacman -Qkk quickshell` reported 123 files and 0 altered files.
- The Qt/Quickshell compatibility check still reports build Qt 6.12.0 versus
  runtime Qt 6.12.1. No package was installed, replaced, downgraded or
  partially upgraded.

The process-level sample after the live profile was applied was:

| Scenario | RSS | PSS | CPU sample |
|---|---:|---:|---:|
| Shell closed surfaces, 12 s | 388464 → 388424 KiB | 242879 → 242838 KiB | 0.3331% |
| STUDIO open, 12 s | 404368 → 404000 KiB | 255157 → 254789 KiB | 0.3331% |

These are short process-level samples, not a controlled comparison with prior
phases and not GPU/VRAM or gaming measurements. The profile itself has no
resident process.

The shell was reloaded after the QML/schema changes and checked for new
Quickshell warnings and Hyprland configuration errors. Existing live
application windows were not used as evidence for private content.

## Performance and lifecycle

The profile renderer is invoked only after a preferences save and writes two
small text files; it is not a daemon and does not poll. The UWSM file affects
future Hyprland-launched applications, while Kitty's generated fragment is
handled by Kitty's own configuration watcher. No additional compositor,
theme daemon, renderer, browser extension or Qt framework was installed.

No gaming or fullscreen performance improvement is claimed. The profile does
not alter Hyprland decoration, VRR, monitor configuration, NVIDIA or EAC.

## Visual evidence

Authentic full-resolution captures are stored outside Git under
`/tmp/after-hours-previews/phase-13/`. The captured application content is
synthetic or repository-local. The STUDIO Application Field is a real QML
surface; the GTK capture is a real Nautilus process launched with an explicit
session-scoped `GTK_THEME=Adwaita:dark`; the Kitty/Dolphin capture uses real
applications and a repository window.

Recommended four images for human review:

1. `desktop-terminal-dolphin.png` — real Kitty and Dolphin with the live
   After Hours shell visible.
2. `gtk-nautilus-dark.png` — real GTK/Nautilus dark-mode capability check.
3. `studio-application-field.png` — real STUDIO preference surface.
4. `phase-12/session-surface.png` — historical reference, not a Phase 13
   application result.

No screenshot of the user's browser, chat, terminal history or private files
was selected. The first attempted capture was discarded by overwriting it
before the final evidence set was reviewed.

## Qt and administrative action pending

The installed CachyOS package remains `quickshell 0.3.2-1.1`, while the
runtime is Qt 6.12.1. CachyOS issue #664 still requests a rebuild and Arch
Extra offers a separate x86_64 `0.3.2-1` artifact. No compatible synchronized
package was found in the configured repositories. The Phase 12 reproducible
PKGBUILD procedure remains the correct owner-authorized path; it requires
explicit permission before installing build dependencies or replacing the
package with `pacman -U`.

## Reversal

For application integration only:

```sh
after-hours-application-profile status
after-hours-application-profile rollback
```

If the helper is not installed, invoke the repository script directly. The
normal installer rollback remains available for files installed by
`scripts/install.sh`. Optional systemd units were not enabled by this phase.

The live profile was applied with a timestamped backup. The current session
does not import UWSM environment files retroactively; GTK validation therefore
used an explicit `GTK_THEME` on the synthetic Nautilus launch. A fresh
Hyprland/UWSM session is still required to validate the generated environment
profile end to end.

## Remaining work for Phase 14

- Compare the application field in longer real-world use before deciding on a
  final art direction.
- Test GTK/libadwaita and Qt applications in a fresh Hyprland login after the
  owner reviews the generated profile.
- Decide whether a licensed icon/cursor family adds enough value to justify a
  separate distribution decision.
- Resolve the Quickshell/Qt package alignment before production stability
  claims.
- Do not add a browser-specific theme or Qt theme daemon without a measured
  portability benefit.

## Isolated application revalidation · 2026-12-16

The current Private Alpha was exercised again in nested Hyprland with the
Noctalia 5.6.0 runtime from release `72439abeb7a8-2d2a2266f2c4`. Applications
used repository-local demonstration content, bubblewrap, private XDG roots,
an isolated D-Bus session and a network-isolated namespace. No application
profile or desktop setting outside that disposable session was changed.

- Firefox 162.0, Dolphin 26.08.3, Kate 26.08.3 and Zenity 4.2.2 mapped with
  their expected identities. Zenity is linked to GTK 4 and libadwaita 1.10.0
  (`ldd`); it was previously mislabeled as a GTK 3 reader in the test notes.
- A separate GTK 3.24.52 client inherited only process-scoped
  `GTK_THEME=Adwaita:dark`. It reported an effective `theme_bg_color` of
  RGB 0.208/0.208/0.208, and the full-resolution capture showed the dark
  surface. A second Zenity process inherited the same variable but remained
  light in the capture. In this environment GTK_THEME therefore provides a
  verified GTK 3 path, not a universal GTK 4/libadwaita dark-mode switch.
- Dolphin and Kate received no Qt override and retained their native light
  style. Firefox used an ephemeral profile. The screenshots are evidence of
  real application composition, not a claim that every application follows
  the After Hours palette.
- The terminal palette journey passed: an already-open Kitty retained its
  dark colors after changing the current Noctalia scheme to Paper; a newly
  launched Kitty and Alacritty used the Paper light palette. This confirms
  the documented boundary that process launch applies the new palette while
  an existing terminal is not rewritten.
- The application color fixture had one stale Guide click coordinate. It
  pointed into the old bar edge where the session group intercepts input.
  The coordinate now matches the tested current bar position. A termination
  wait in the new application fixture also stopped calling the strict `/proc`
  identity inspector during Hyprland's short close-publication race; it now
  observes the verified child client list while waiting and retains strict
  identity checks for all subsequent actions.

Current persistent captures are under
`$XDG_STATE_HOME/after-hours/previews/daily-driver-feature-closure/2070eaa/application-integration/`.
The two `terminal-palette` captures and the two application-boundary captures
were reviewed at native 1366×768 resolution. `bash tests/validate.sh`, Python
fixture compilation and `git diff --check` passed; the targeted live
application fixtures also passed after commit `2070eaa`. These nested runs
are not physical owner acceptance or fresh-login UWSM validation.

The distribution preflight remains content-addressed. The build manifest in
`desktop-capabilities-15-release` is bound to project revision
`72439abeb7a884d347de21fc6b1e1a88019f2ba9`: planning against the newer test
checkout without an explicit revision correctly failed with
“Artifact provenance does not match the selected After Hours revision”.
Planning the same artifact against its exact audited revision passed and
resolved the already-selected release. No runtime was rebuilt or staged for
test-only changes. Clean Arch validation, another distribution, a project-wide
license grant and redistribution-rights review remain open.
