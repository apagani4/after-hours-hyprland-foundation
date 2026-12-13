# ADR 0048 — Workspace map inside the Noctalia plugin

**Functional on the isolated Hyprland 0.57.2 session. Visual acceptance pending.**

The metadata list showed class names and coordinate pairs which did little to
help users recognize a workspace. The replacement shows the selected
workspace as a proportional outline. Its windows use current compositor
positions, clipping at the output boundary. A separate list stays usable for
windows with missing geometry. Workspace groups show the current workspace
on each output and let a user browse without changing focus in the desktop.

Use Noctalia's declarative compositing transforms and its existing popups.
Motion transforms offset the tiles from normal layout and carry their input
regions. The plugin uses application icons and labels. It does not duplicate
the dock's image capture or compositor services. Illogical Impulse's
per-output workspace math confirms why transforms and scale must be applied
before placing windows. Caelestia's workspaces similarly derive the active
workspace from each monitor. No code or visuals from those projects are
bundled. [Noctalia declarative UI](https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/declarative-ui/)
· [Illogical Impulse overview](https://github.com/end-4/dots-hyprland/blob/cbd6bd02f805/dots/.config/quickshell/ii/modules/ii/overview/OverviewWindow.qml)
· [Caelestia workspaces](https://github.com/caelestia-dots/shell/blob/e357dfb27efd/modules/bar/components/workspaces/Workspaces.qml)

Query outputs, workspaces, clients and focus together through Hyprland's
batch IPC. Subscribe only while open. A one-second refresh while visible
covers floating moves and resizes without matching events. Skip rebuilding
the view when the snapshot is identical. Dispatch in the same
compositor evaluation that validates the workspace and window identity.
The client guard checks address, PID, mapped state and initial class.
Moves use existing normal workspaces and retain focus on the original
output. Special workspaces may be inspected when present. Activation and
moves to them are outside the current interaction.

`tests/workspace-model.lua` validates rotation, off-screen clipping, empty
outputs and exact dispatch guards. `tests/fixtures/spatial_review.py` opens
the real panel from the bar, selects and activates a window with keyboard
input, navigates to an empty workspace, moves a client across outputs,
floats it, cancels and closes the exact client. The private compositor has a
1366×768 landscape output and a rotated 1920×1080 physical output at 1.25.
The terminal fixture verifies that navigation keys stay in the panel.
No live images are requested by the overview. The dock continues to own
its on-demand images.
