# Private beta technical review

The local candidate combines Noctalia v5.6.0 with patches 0001–0015
and leaves the official CachyOS runtime and historical shell available.
Verified on CachyOS x86-64, Hyprland 0.57.2 and Aquamarine 0.16.0.
The [development log](../development/beta-candidate-progress.md) preserves
the initial state and the evidence chain.

| Area | Quality | Evidence and limits |
| --- | --- | --- |
| A · Build and test boundary | Functional | Clean pinned replay. 207 of 207 Meson tests. Independently checked private display, command socket, event socket, bus, output and client identity. |
| B · Daily use and dock | Functional / Experimental extension | Guide to actual apps. Launcher search, native app identity, grouped windows, real thumbnail pagination, exact window action, keyboard, Escape and click outside. The opt-in `after-hours/window-tools` plugin adds recoverable minimization through a private special workspace, exact address/PID checks and stale-client cleanup. Other compositors, capture absence and owner pointer acceptance remain open. |
| C · Overview | Functional | Window geometry and workspace changes observed on landscape and rotated fractional outputs. Activation, movement, close and empty workspaces tested. Overview shows geometry and metadata. Thumbnails belong to the separate on-demand gallery. |
| D/E · Visual treatment and Studio | Functional | Stable draft controls, independent palette, wallpaper and dock changes, real application and durable undo record. The isolated test interrupted Apply before the second write and recovered. Native same-value ownership and inherited-scope sharp edges remain. |
| F · Application integration | Functional for supported terminals | New Kitty and Alacritty launches from Guide can opt in to the active custom palette. Other apps keep their native appearance. Existing windows keep their own colors. |
| G · Services | Functional within the tested boundary | Private notification and clipboard calls, two dummy PipeWire sinks, real Haruna on a local clip and synthetic MPRIS artwork, capability and empty states. Lock, logout, hardware audio and portal permissions need owner-led testing. |
| H · Stability and fullscreen | Functional in nested review | Tested runtime/supervisor interruption, per-output fullscreen and widget modes. Three 6 s samples per measured phase. CPU, RSS and PSS refer to the nested setup. GPU, frame times and games are outside these results. |
| I · Access and locale | Experimental | Spanish Guide at 960×540 with high contrast, 115% text and animations off. Visible Tab focus and Escape. Studio at 931×511. Remaining translation and assistive-technology coverage is open. |
| J · Private staging | Functional locally | Dry-run, detached clean launch, update, user preferences, failed activation with running session, rollback, idempotent restore and guarded stale-record cleanup. Native preference migration validates TOML, backs up the target and rewrites only declared staged-release asset paths. Position previews plus native mode/scale/orientation save/reapply use the same confirmation watchdog and fail closed on topology/capability changes. Local compatibility matrix in [the staging procedure](../development/beta-stage.md). |
| K · Private beta | Candidate | Suitable for opt-in technical review on the validated platform. Physical interaction, artistic acceptance, licensing for wider distribution and a clean second machine remain open. |

## Defects and disposition

- Critical · Nested tests could inherit the wrong identity. The current runner
  verifies socket ownership and distinguishes verified synthetic clients.
  Stale target tests fail closed. Runtime recovery also checks process identity.
- High · Interrupted Studio apply could leave mismatched theme settings.
  The intent journal now records its writes and offers recovery. Recovery is
  conditional on the values that are still present. Noctalia's config IPC
  materializes an override when the prior value was inherited.
- High · The installed runtime cannot be identified by a build directory
  name. An executable digest, checked source replay, patch series and
  asset manifest now accompany the release.
- Medium · The dock once gave competing focus cues. Current selection has
  a thinner outline and compositor focus has a text label. Paged captures
  have a bounded queue and are discarded on page change and dismissal.
- Medium · The upstream golden file emitted five different decimal strings
  with toml++ 3.5. Patch 0008 verifies the expected bytes for that library and
  checks the original numeric data independently.
- Medium · Guide and Studio ran out of space on small outputs. Compact
  controls, stable alignment and a shorter Spanish action label were checked
  again on real outputs. Keyboard semantics and long translations still
  need broader coverage.
- Medium · Hyprland has no general minimize dispatcher. After Hours now has
  an opt-in special-workspace implementation with bounded origin metadata and
  exact identity checks. It is Functional / Experimental; tiled geometry after
  topology changes and owner pointer acceptance remain open.
- Medium · Display persistence is explicit and never automatic at login. Native
  mode/refresh, scale and orientation previews now exist with schema 2,
  overlap checks and rollback; workspace assignment, hotplug and physical
  output acceptance remain open.
- Medium · Traditional title-bar buttons remain pending. Hyprbars is not part
  of the private release because it is an external compositor plugin requiring
  separate permission and a matching build.
- Medium · A previous session could leave recovery markers when a managed user
  unit was already active under a newer compositor session. Restore now checks
  unit activity before starting it; a separately guarded `recover-stale` path
  cleans only a verified dead session and refuses live identities.
- Low · Moving native preferences between staged release prefixes previously
  had no safe boundary. The explicit migration path copies only two native
  TOML files, backs up the target and excludes caches, histories, clipboard
  data and in-flight STUDIO state.
- Low · The spatial review once captured a panel during its opening transition
  and retained a redundant workspace tooltip over the content. The fixture
  now waits for the settled state and the overview rail no longer emits that
  overlapping tooltip; the stable overview review passes exact close and
  cross-output actions.

## Continuation

1. Review the staged candidate manually with the owner on the local platform.
   Record physical keyboard and pointer feedback separately from nested fixtures.
2. Test the capture-disabled path, long-text/localization edge cases, screen
   readers and unusual output changes in isolation.
3. Validate PipeWire devices, portal sharing, suspend/resume and locking with
   the necessary permission. Keep fullscreen synthetic evidence separate
   from any later gaming review.
4. Rebuild and stage on clean Arch. Review a project-wide license and
   distributable dependency notices before any external distribution.

## Daily-use closure update · 2026-12-15

The selected private release is `302e4c6e7915-2d2a2266f2c4`, source commit
`302e4c6e79153027bf53f6f543402fc6a4a5bdb6`; the previous
`7f99f88bcb86-2d2a2266f2c4` is retained. The session remains stopped. The
release uses the already built and re-audited Noctalia v5.6.0 executable
(`2d2a2266…e52439e1`, upstream `a5444b9`, fifteen patches, generic release
build). No native runtime source changed, so the historical 207/207 Meson
result was not rerun or represented as a new result.

New nested reviews against the staged package passed for native widget-role
composition and partial-apply messaging, System/Clipboard routes from Desktop
Tools, compact 931×511 controls, and save/apply/undo/import/restart/conditional
recovery. The package includes Ambient Instrument 0.10.0. The optional
touchpad controls are exposed only when Noctalia reports a touchpad; typed
helper apply/reset and the UI transaction were tested against isolated
Hyprland values, not physical touchpad hardware. Fastfetch now autodetects the
distribution logo instead of assuming CachyOS.

The feature remains Functional/Experimental. Compact explanatory copy is
dense, behavior with physical touchpads and non-CachyOS systems remains
unverified, and project-wide licensing plus a clean second-machine review
still block a broader beta claim. See the commit-scoped evidence directory
and the latest continuity entry.
