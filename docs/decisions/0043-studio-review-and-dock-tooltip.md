# ADR 0043 — Studio review flow and dock tooltip ownership

Studio 0.5 keeps the composition contract from ADR 0042. A centered native
panel uses Colors, Wallpaper, Bar and dock, and Review views. The applied
summary comes from native settings and wallpaper state. A draft belongs to
the current opening. Review shows the chosen wallpaper sample alongside a
diagram of a recognized bar/dock preset, colored from the chosen palette.
Display overrides and the live arrangement of applications are outside the
diagram.

The previous all-in-one form exceeded its height even at 931 × 1040 logical
pixels. Refining the cards would preserve that placement problem. The
[5.6 panel API](https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/declarative-ui/)
provides a host-owned panel, native buttons, transient state and scrolling.
Those are sufficient for this flow. A native Studio window would be justified
for an adaptive multi-pane editor or live compositor preview. Generic native
preferences stay in Settings. The panel sits outside the bar's clipped,
pointer-oriented declarative tree.

Apply builds a list of changed, supported values with an inverse for each
operation. It rejects unreadable prior values before writing. A failed
command triggers each inverse for the acknowledged prefix in reverse order.
Undo checks that these values still match the completed operation before
restoring them. The inverse writes effective values, so it can leave an
explicit native override where the original value came from the seed. Undo
is in memory. An interruption during IPC has no crash journal. A non-custom
palette source or an unavailable previous wallpaper must be managed through
Settings first. No additional settings file or background process is needed.

Compact top uses a flush solid band and a bottom dock. A low-opacity open edge
was tested and dropped when the Paper controls lost contrast over Viaduct.
Left dock uses a continuous inset top surface and moves apps to the side. Bottom bar puts
navigation at the bottom and apps on the opposite side to prevent overlapping
edge reservations. The main Viaduct seed keeps a continuous surface, with a
search entrance, workspace indicator, time/media, and a utility group.
Workspace order, widgets, favorites and the behavior overlays stay under
their existing owners. Existing saved overrides continue to take precedence.

The dock gallery's open path destroyed the tooltip, but a delayed hover
callback on the owner could recreate it after keyboard movement. Patch
0007 suppresses that callback on the owning dock instance only while the
gallery is present. The close and output teardown paths clear the ownership
flag. Gallery capture, selection, focus guards and context actions still use
their existing native paths. The previous binary remains a recovery option.

Status is Functional for the tested workflows and Experimental for appearance
and comprehensive accessibility. See the [product review](../audit/product-review.md)
for the remaining cases.
