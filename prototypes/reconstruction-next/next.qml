import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import "./" as Local

// Night Assembly is an isolated, user-invoked visual shell study. It is not
// imported by components/quickshell/shell.qml and does not replace the live
// configuration.
Scope {
    id: root

    property string scenario: Quickshell.env("AFTER_HOURS_NEXT_SCENARIO") || "empty"
    property string screenFilter: Quickshell.env("AFTER_HOURS_NEXT_MONITOR") || ""
    property string assetRoot: Quickshell.env("AFTER_HOURS_ASSET_ROOT") || ""

    IpcHandler {
        target: "after-hours-next"
        function scenario(name: string): void {
            var allowed = ["empty", "apps", "launcher", "controls", "media", "overview"]
            if (allowed.indexOf(name) >= 0) root.scenario = name
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: surface
            required property var modelData
            screen: modelData
            visible: !root.screenFilter || modelData.name === root.screenFilter
            color: "transparent"
            aboveWindows: true
            focusable: true
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; left: true; right: true; bottom: true }

            Local.AfterHoursSurface {
                anchors.fill: parent
                screen: modelData
                scenario: root.scenario
                assetRoot: root.assetRoot
            }
        }
    }
}
