import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

import "./" as Local

// Standalone visual reconstruction. It is intentionally not imported by the
// active shell. Run it from this worktree with:
//   AFTER_HOURS_RECON_MODE=lumen qs -n -p reconstruction.qml
// Optional scenarios: empty, apps, launcher, controls.
Scope {
    id: root

    property string mode: Quickshell.env("AFTER_HOURS_RECON_MODE") || "lumen"
    property string scenario: Quickshell.env("AFTER_HOURS_RECON_SCENARIO") || "empty"
    property string monitorFilter: Quickshell.env("AFTER_HOURS_RECON_MONITOR") || ""
    property string assetRoot: Quickshell.env("AFTER_HOURS_ASSET_ROOT") || ""

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window
            required property var modelData
            screen: modelData
            visible: !root.monitorFilter || modelData.name === root.monitorFilter
            color: "transparent"
            aboveWindows: true
            focusable: true
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; left: true; right: true; bottom: true }

            Local.ReconstructionStudy {
                anchors.fill: parent
                mode: root.mode
                scenario: root.scenario
                screen: modelData
                assetRoot: root.assetRoot
            }
        }
    }
}
