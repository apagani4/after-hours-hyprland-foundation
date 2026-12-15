# Visual Cohesion & Everyday Polish — continuity

This checkpoint is intentionally narrow: it improves the existing five
appearances without adding a theme, a runtime patch or a second settings
authority.

## Implemented

- Reduced the generated first-run calendar footprint and softened its material
  while preserving output-local placement and native widget ownership.
- Made the authored Atelier and Tidal widget studies responsive on first run;
  their prior absolute coordinates clipped at 1366×768. Existing native
  Settings state is never rewritten.
- Consolidated Viaduct's utility controls into a visible system group. The
  default is no longer an accordion, because the first visual review showed
  that the resting state hid useful controls.
- Set explicit Basic Settings defaults in all five After Hours profiles while
  preserving the native Advanced toggle and saved preference round-trip.
- Reduced Basic Settings' sidebar to everyday native routes while keeping
  the complete registry available through Advanced, search and an already
  selected advanced page. This is progressive disclosure, not a second
  settings authority.
- Reworked Studio's composition sheet with a real wallpaper sample, larger
  palette swatches, an explicit bar/dock diagram and honest Applied/Draft
  status rows.
- Tuned the other profiles' calendar/media dimensions locally rather than
  replacing their visual identities.
- Unified dock icon depth by disabling per-icon shadows in Paper, Atelier and
  Tidal; their surface shadows and active indicators remain unchanged.
- Replaced Studio's text-only choice list with image-backed, keyboard-focusable
  tiles and separated title/status text for Applied and Pending choices.
- Removed repeated desktop clocks from Paper, Atelier and Tidal. Paper now uses
  a compact calendar, while Atelier keeps its calendar/media study and Tidal
  keeps its activity-conditioned visualizer. The three bars now expose
  explicit navigation, date, media and system groups using native controls.
- Removed stale first-run overlay definitions for the retired Atelier and Tidal
  desktop clocks. The overlay still adjusts only the authored media or
  visualizer studies that remain in each profile's widget order.
- Enabled Noctalia's native workspace `focus_hint` style in all five profiles:
  labels remain available, the focused app icon provides context when a
  workspace is in use, and focus highlighting stays output-local.
- Kept the verified seven-column grid while using the native two-dimensional
  box-fit path: Paper and Atelier seed at 280×320 on normal outputs and at
  260×298 below 620 logical pixels, with positions derived from the dock
  reserve. Existing native widget state remains authoritative.
- Compiled the pinned Hyprbars source externally and validated its close/
  maximize title controls only in the nested compositor. It remains an
  Experimental POC and is not a release dependency.

## Verification

The focused nested tests run with private Wayland, D-Bus and XDG state:

- everyday review: Guide, shortcuts, launcher search, terminal, files,
  audio, notifications, clipboard, Settings, Studio and Overview — passed;
- Studio review at 931×511, including pointer Draft/Apply and interrupted
  recovery — passed;
- Ambient Instrument idle, expanded and compact live render — passed;
- Settings Basic/Advanced pointer route and restart persistence — passed;
- Settings Basic sidebar disclosure and Advanced rebuild were exercised in the
  patched release; the complete 207-test native suite passed with the
  versioned source assets supplied explicitly.
- five-appearance matrix at 1366×768, including the corrected Atelier and
  Tidal widget bounds — passed;
- full-resolution review of the three formerly shadowed docks — passed;
- Studio 931×511 tile selection, Apply and interrupted recovery — passed;
- repository validation, shell syntax, TOML parsing and diff hygiene — passed.
- The new profile seeds pass TOML parsing. Release
  `3d79ac6d3872-1a3545f82e19` passed the isolated five-profile matrix,
  Everyday/Guide/apps, Studio 931×511 with recovery, Ambient Instrument and
  Settings Basic/Advanced.
- The first matrix capture exposed the 300 px Saturday-column clip; it was
  corrected and the matrix was rerun on the subsequent release.
- Paper and Atelier short-output captures at 960×540 initially showed dock
  overlap; the two-dimensional compact seed and bottom-reserve placement were
  added, then recaptured with all columns visible.
- Release `15012538f74a-c747770a9fe4` compiled the fourteen-patch series and
  passed the 207/207 native suite with its persistent source assets. Its
  nested Settings capture shows the Basic sidebar disclosure and the full
  Advanced registry after the toggle; it remains staged and is not activated.
- Made the first-run calendar seed mode-aware: everyday uses a 260×298
  compact composition, ambient retains 280×320, and gaming keeps widgets
  hidden. Native Settings state remains authoritative.
- Localized the existing STUDIO surface through the native plugin translation
  catalog: section names, Applied/Draft/Pending states, preview explanations,
  actions and recovery feedback now follow the selected language. Product
  names and the transaction model remain unchanged.
- Localized the remaining everyday After Hours surfaces through the same
  catalog: spatial overview states/actions, Ambient Instrument playback
  labels, Media Ribbon controls and the Studio bar tooltip. Compositor and
  MPRIS identifiers remain untouched.
- Increased STUDIO's choice hierarchy without changing its transaction model:
  palette tiles now carry real wallpaper samples, a compact swatch strip and
  explicit Applied/Pending markers; the tested 931×511 viewport still keeps
  the footer usable and the first three choices readable.
- Reorganized Viaduct's native bar into a material field composition: launcher,
  workspaces and Overview share navigation, while a restrained translucent
  field lets the artwork remain present and native system groups retain their
  own surfaces. Guide and everyday routes remain discoverable.
- Added a first-run Viaduct ambient field: a softened native calendar anchors
  the left side, while the existing Ambient Instrument appears beside it only
  in ambient mode, on sufficiently wide outputs and during real playback. The
  narrow fallback remains calendar-only and existing Settings state wins.
- Made Ambient Instrument's existing `background` choice real: the wide
  Viaduct ambient field can now render the cover, metadata, progress and
  transport directly over the desktop instead of drawing a redundant outer
  card. The default remains material-backed for compatibility, and the
  fixture verifies both treatments plus compact mode.
- Aligned the open Viaduct media field with the calendar's vertical axis and
  added a restrained editorial reading plane behind only the metadata column.
  The cover remains open to the artwork, while the material-backed default and
  native widget authority remain unchanged.
- Reused the existing 260×298 compact seed for first-run ambient calendars.
  This reduces the calendar's visual weight beside the 680×250 media field
  without rewriting saved widget layouts or adding another behavior mode.
- Replaced STUDIO's combined applied summary with three compact state chips for
  Colors, Wallpaper and Bar and dock. Each chip reads native applied/draft
  state while preserving the existing transaction and rollback model; the
  931×511 footer remains accessible.

The personal compositor and personal applications were not used for input or
mutation. Evidence was first generated under the working persistent review
directory; after the source commit, the release evidence is copied to
`$XDG_STATE_HOME/after-hours/previews/visual-cohesion/<commit>/` and `latest`
is updated only to that reviewed revision.

## Remaining

The Basic Settings sidebar is now less dense, but its final grouping and
labels remain subject to owner review. The bar/dock language is improved but
not owner-accepted. Hyprbars remains a
nested-only Experimental POC; safe minimize/title-button distribution,
universal GTK/Qt/Firefox theming, physical hardware acceptance and gaming
claims remain outside this checkpoint. The official Noctalia binary is not
available in PATH for a binary-to-binary performance comparison. The
clock-removal/profile-group and responsive calendar changes are Functional
pending owner acceptance and remain reversible.
The STUDIO and everyday-surface localization are Functional/Experimental
until fresh Spanish nested captures confirm the catalog and layout without
truncation. The native overview and media interaction models remain unchanged.
The STUDIO choice hierarchy is also Functional/Experimental pending owner
review; it changes presentation only and does not create a second settings
authority. The state ledger is likewise Functional/Experimental: it clarifies
the existing applied/draft values without changing how they are written.
The Viaduct field bar is Functional/Experimental pending comparison by the
owner across wallpapers, scales and physical input. The other four profiles
were not rewritten by this change.
The Viaduct ambient field is Functional/Experimental; it has been validated
with synthetic MPRIS data in the nested compositor but remains pending owner
review and a physical daily-player session.
The Ambient Instrument open-field treatment is Functional/Experimental; it is
validated in the nested compositor and remains subject to visual review on
light surfaces and physical playback. The latest refinement aligns the media
and calendar axes and keeps the open text legible without restoring a full
outer card. The ambient first-run calendar now uses the compact seed as well;
existing native widget state remains untouched.

## Continuation · compositor controls and modular system widgets · 2026-12-15

Current code and captures were reviewed against the 15-patch Noctalia v5.6
release runtime. The compositor preferences panel passed isolated pointer
Draft/Apply, exact option readback, runtime restart persistence and baseline
reset. System Atlas's five individual widget entries and combined compact /
expanded forms passed the native editor test. Visual review found and fixed
the GPU module overflowing a 210×100 tile, redundant nested material on the
combined widget, and the combined detail row exceeding its tile. A live
settings update also exposed a missing helper reference that had escaped the
earlier persistence-only assertion; the runtime fixture now rejects this
class of Luau error. The Paper calendar's stale color option was removed
after native logs identified it as unsupported.

Hyprbars again passed a real pointer path in the nested compositor against
synthetic clients and the exact 15-patch runtime. The plugin remains optional
and Experimental. Release manifest handoff is fixed and is being verified
through the unified manager's clean stage/update/rollback fixture.

The unified release fixture passed after making archive selection relative
to the requested source commit; the prior fallback revision predated the
compositor-preferences helper and had previously been rejected by git-archive
for that absent path. Guide and Overview were then opened through isolated
pointer input in the updated release, and rollback returned the preserved
old release with its edited favorites intact. The final private selection is
023892f1604f-2d2a2266f2c4; its session remains stopped and owner daily/visual
acceptance remains pending.
