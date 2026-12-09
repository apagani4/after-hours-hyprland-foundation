//@ pragma DropExpensiveFonts

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import "./" as Local

// One visual runtime per monitor. Persistent regions (desktop, rail and dock)
// share the same native models; the input mask is limited to the rail/dock
// while the modal state is closed. A modal state temporarily owns the full
// surface and requests keyboard focus on demand.
Scope {
    id: root

    property string scenario: Quickshell.env("AFTER_HOURS_NEXT_SCENARIO") || "empty"
    property string screenFilter: Quickshell.env("AFTER_HOURS_NEXT_MONITOR") || ""
    property string assetRoot: Quickshell.env("AFTER_HOURS_ASSET_ROOT") || ""

    Local.NextPreferences { id: preferencesModel }
    property var preferences: preferencesModel

    function setScenario(next) {
        var allowed = ["empty", "apps", "launcher", "controls", "media", "overview"]
        if (allowed.indexOf(next) >= 0) root.scenario = next
    }

    IpcHandler {
        target: "after-hours-next"
        function scenario(name: string): void {
            root.setScenario(name)
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: shellWindow
            required property var modelData
            screen: modelData
            visible: !root.screenFilter || modelData.name === root.screenFilter
            color: "transparent"
            aboveWindows: true
            focusable: root.scenario !== "empty"
            WlrLayershell.namespace: "after-hours-next"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: root.scenario !== "empty"
                ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            anchors { top: true; left: true; right: true; bottom: true }

            Local.AfterHoursSurface {
                id: shellSurface
                anchors.fill: parent
                screen: modelData
                scenario: root.scenario
                assetRoot: root.assetRoot
                preferences: root.preferences
                controller: root
                surfaceRole: "full"
            }

            // Region children are combined into one click mask. Outside the
            // rail and dock, ordinary applications receive pointer input.
            Region {
                id: persistentInputMask
                Region { item: shellSurface.railRegionItem }
                Region { item: shellSurface.dockRegionItem }
            }
            mask: root.scenario === "empty" ? persistentInputMask : null
        }
    }
}
