# Components

Future shell components live here as independently testable units. Keep
Hyprland IPC, audio, notification, portal and session integration behind
small adapters so the UI can be replaced without rewriting system behavior.

The current Quickshell shell keeps visual controls in
`quickshell/ui/`. `AHButton`, `AHIconButton`, `AHSlider`, `AHSwitch`,
`AHSegmented`, `AHSearchField` and `AHSwatch` share the tokens in `Theme.qml`
but remain ordinary Qt Quick Controls, preserving focus and keyboard behavior.
`ComponentGallery.qml` is an executable development surface, not a permanent
desktop panel. `WindowAtlas.qml` is the first demand-loaded contextual surface;
it reads Quickshell's live Hyprland workspace/toplevel models and never stores
window screenshots by default. Its optional in-memory screencopy path is
explicitly preference-gated. `LivingField.qml` is a non-interactive bottom
layer for empty workspaces; it withdraws when real work or another shell
surface needs the space.
