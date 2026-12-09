import QtQuick
import Quickshell
import Quickshell.Wayland
import "./" as Local

// Launch only for visual comparison, for example:
// AFTER_HOURS_VISUAL_STUDY=print qs -n -p visual-study.qml
// This overlay is a synthetic prototype and is not part of the active shell.
Scope {
    id: root
    property string mode: Quickshell.env("AFTER_HOURS_VISUAL_STUDY") || "print"
    property string monitorName: Quickshell.env("AFTER_HOURS_VISUAL_MONITOR") || ""

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: !root.monitorName || modelData.name === root.monitorName
            color: "transparent"
            aboveWindows: true
            focusable: false
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; left: true; right: true; bottom: true }

            Local.VisualStudy {
                anchors.fill: parent
                mode: root.mode
            }
        }
    }
}
