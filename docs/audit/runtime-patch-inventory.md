# Runtime patch inventory at Noctalia 5.6.0

This is a retention review against the pinned source and the patched binary,
not a patch-removal test. Keep the existing replay order until a replacement
passes the corresponding nested and native tests. An upstream candidate is
a proposal, not a statement that an upstream equivalent already exists.

| Patch | Purpose | Retention and ownership |
| --- | --- | --- |
| 0001 | Per-group capsule thickness | Keep for grouped bar profiles. Upstream candidate. |
| 0002 | Per-group contextual panel | Keep for group-specific controls. After Hours policy over a reusable mechanism. |
| 0003 | Dock picker for grouped windows | Keep as gallery foundation. Upstream candidate. |
| 0004 | Output-scoped widget visibility | Keep for contextual desktop widgets. Upstream candidate. |
| 0005 | Dock window index and layout | Keep as gallery infrastructure. Upstream candidate with 0003. |
| 0006 | Dock window gallery | Keep for current dock behavior. After Hours presentation. |
| 0007 | Tooltip ownership during gallery display | Keep with gallery. Upstream candidate if the gallery lands. |
| 0008 | toml++ 3.5 golden and decoded-value assertions | Keep for the pinned dependency replay. Upstream test candidate. Runtime-neutral. |
| 0009 | MPRIS transport capabilities in Luau | Keep for truthful action availability. Upstream candidate. |
| 0010 | Distinct gallery focus, selection and hover | Keep with gallery. Upstream usability candidate with 0006. |
| 0011 | Temporary dock reveal with launcher | Keep as base of the fullscreen reveal. Upstream candidate. |
| 0012 | Progressive bar controls and Spanish labels | Keep for current Settings hierarchy. After Hours policy with reusable strings. |
| 0013 | Settings adaptations for narrow windows | Keep for compact panels. Upstream responsive-layout candidate. |
| 0014 | Basic sidebar disclosure | Keep for current Settings hierarchy. After Hours policy. |
| 0015 | Localized names for plugin desktop widgets | Keep for native catalog discovery. Upstream candidate. |
| 0016 | Per-output fullscreen launcher layer promotion | Keep for explicit reveal. Upstream candidate with input lifecycle tests. |
| 0017 | Click-through bar and dock input when closed | Keep for fullscreen input ownership. Upstream candidate with 0016. |
| 0018 | Context for shell input and LockKeys OSD | Keep for active-workspace/output routing. Upstream candidate for routing. Gaming OSD policy belongs to After Hours. |
| 0019 | Commit dock input-region changes and dismiss after dock action | Keep for first-click routing. Upstream candidate split into region lifecycle and launcher behavior. |
| 0020 | Restore caller XDG roots at native DesktopEntry launch | Keep for Launcher, dock and taskbar. Upstream candidate for explicit profile isolation. |
| Hyprbars 0001 | Bind titlebar actions to the decoration owner's address, PID and state | Optional After Hours adapter. Omit from the default runtime. Verify ABI and identity before use. |

The Hyprbars README describes its separate build and safety boundaries.
`patches/noctalia-v5.6/LICENSE.upstream` is the license accompanying the series.

## Portability and architectural decisions

- The active shell scripts, Noctalia integrations and compositor configuration
  contain no literal personal home path, fixed NVIDIA selector, or mandatory
  CachyOS selector. The `DP-1/DP-3` literal in `scripts/beta-stage.py:326` is a
  doctor detection pattern. The hardware example uses placeholder output IDs.
  The CachyOS 5.6.0-2.1 extraction is the documented local recovery runtime.
  Clean-install portability on another distro requires its own test.
- The nested comparison attributes less than 0.3% of one core to the Noctalia
  process in the sampled idle scene. The tested optimization removes several
  avoidable child starts and writes in that window. The single comparison
  does not establish a CPU or RAM improvement. Rewriting the shell, native
  WindowSwitcher or Luau Overview has no demonstrated idle payoff here.
- If interaction latency becomes a problem, measure open-to-first-frame and
  focus-to-activation over repeat trials before selecting a backend. Overview
  uses Hyprland snapshot IPC when open. A native switcher has a separate role
  as a rapid keyboard focus path. Comparing their timings requires matching
  a single journey. If a memory budget becomes binding, attribute PSS to
  allocations and compare a native-only profile with matched visibility
  before proposing a patch.
- The two confirmed UI warnings were fixable in Luau. The benchmark found
  no new defect requiring C++. Avoid changing the render or input pipeline
  without a targeted reproduction, and prioritize upstreaming narrowly
  testable fixes to reduce future replay and ABI work.
