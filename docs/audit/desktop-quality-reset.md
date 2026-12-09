# Desktop Quality Reset — audit and acceptance status

Date: 2026-12-09

This audit distinguishes code presence from product maturity. The labels are:

- **Experimental** — a reversible study or hypothesis.
- **Functional** — the core path exists and has live evidence, but refinement
  or owner acceptance is missing.
- **Polished** — visually reviewed and usable in the tested scenarios; still
  not an owner-approved final identity.
- **Accepted** — explicitly approved by the owner. None of the new visual
  direction is marked accepted in this mission.

## Current inventory

| Area | Status | Evidence / limitation |
|---|---|---|
| Quickshell shell lifecycle | Functional | Live repo-backed instance loads and reloads; Qt 6.12.0/6.12.1 warning remains. |
| Waybar recovery | Functional | Existing fallback remains available; not removed or globally replaced. |
| Shared application icons | Polished for tested paths | Kitty, Dolphin and Firefox resolve through the active theme; unknown-app fallback remains explicit. |
| FieldBar | Polished for the reviewed scenarios | Real workspaces, focused context, clock, labelled actions, tray/status and tooltips; owner acceptance pending. |
| ApplicationDeck | Polished for the reviewed scenarios | Content-sized shelf, real icons, cross-workspace/monitor grouping, direct pin/reorder actions, guarded context actions and measured persistent reservation. |
| WindowRibbon | Functional | Reuses the corrected app-id/icon path; remains fallback when the dock is disabled. |
| INDEX | Polished for the reviewed scenarios | Search covers desktop entries, deliberate live-window queries and shell actions; initial results omit live titles; full pointer acceptance pending. |
| MIX / audio | Functional | Existing PipeWire controls remain; not redesigned as part of this focused reset. |
| STUDIO / preferences | Functional | Schema 11 loads, remains staged and visible; dock behaviour is configurable without a parallel editor. |
| Orbit LivingCanvas | Experimental | Captured and intentionally not default; duplicates dock actions and carries composition risks. |
| Editorial LivingCanvas | Experimental | Structurally distinct study captured; not default and not accepted. |
| Quiet empty desktop | Polished study | Wallpaper + FieldBar + content-sized dock is the selected reversible default for this mission. |
| Dynamic workspaces | Functional | Bar and context destinations derive from live positive IDs; full owner workflow pending. |
| Multimonitor | Functional | Per-monitor bars/decks and independent output capture were checked; hotplug/fullscreen acceptance pending. |
| Drag-and-drop window management | Experimental | Existing Atlas path remains; not expanded in this reset. |
| Alt+Tab | Functional / external compositor path | Hyprland shortcut exists; no new visual switcher was introduced here. |
| Notifications | Functional | Existing SwayNC path remains; no notification redesign in this reset. |
| Calendar, network, Bluetooth, energy | Partial | Existing shell/session capabilities vary; no claim of a complete unified control surface. |
| Clipboard, capture, OCR, recording | Partial | Existing optional helpers remain; not promoted by this reset. |
| Lock/session/inactivity | Functional | Previous phase implementation retained; physical unlock acceptance remains owner work. |
| App appearance bridge | Functional | Session-scoped integration from prior phase retained; fresh-login validation remains. |
| Gaming profile | Pending | No benchmark or fullscreen/VRR claim was made. |
| Installer, backup, rollback | Functional | Repository mechanism retained; this mission also created a timestamped live preference backup. |
| Public distribution | Pending | No push or publication; license/resource audit remains before release. |

## Structural comparison

### A — Selected: quiet field

The wallpaper carries the broad atmospheric composition. FieldBar carries
orientation and explicit actions. ApplicationDeck is a compact, content-sized
application and window instrument that appears even on an empty workspace. The
desktop has fewer duplicated launch surfaces, no permanent canvas process, and
the bottom dock reserves its actual working space.

### B — Rejected as default: editorial canvas

The empty workspace is split into an asymmetric reading field with a large
clock, direct action row and favorite list. It is a real alternative, not a
color variant, but the live capture shows that it still duplicates the dock and
spends too much space on a decorative starting composition.

### C — Historical study: orbit canvas

The orbit arrangement is retained in history and as an opt-in study. It was
the clearest source of the initial quality failure: large geometry for a small
set of apps, repeated favorites and missing icons that became initials.

The selected composition is therefore a product-quality decision, not a final
art-direction approval.

## Review checklist

- [x] Reproduced the empty workspace with the real wallpaper helper running.
- [x] Identified the black background as a missing `hyprpaper` lifecycle, not
      as a deliberate layer opacity choice.
- [x] Verified icon-theme resolution independently of the shell.
- [x] Replaced the shared `source.length` failure path.
- [x] Captured empty, tiled, dock, context menu, INDEX and STUDIO states.
- [x] Tested a real context target against a live synthetic toplevel.
- [x] Checked that tiled windows end above the reserved dock region.
- [x] Compared two structurally different empty-workspace studies.
- [x] Compared persistent, floating, auto-hide and smart dock modes against
      real client geometry, restoring persistent mode afterwards.
- [x] Verified the optional user service is syntactically valid even before its
      installed background helper exists; when installed it restores hyprpaper
      before Quickshell.
- [ ] Owner performs pointer and keyboard acceptance.
- [ ] Owner reviews the selected direction and decides whether the canvas
      should remain an optional feature in the next public profile.
