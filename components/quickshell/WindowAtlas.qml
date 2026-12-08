import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "./ui" as Ui

Item {
    id: atlas

    required property var shell
    required property var theme
    property bool motionEnabled: theme.motionEnabled
    property int selectedWorkspace: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    focus: true

    function close() { shell.closeOverlays() }
    function activateWorkspace(workspace) {
        if (workspace && workspace.activate) workspace.activate()
        selectedWorkspace = workspace ? workspace.id : selectedWorkspace
    }
    function activateWindow(toplevel) {
        if (!toplevel) return
        if (toplevel.activate) toplevel.activate()
        shell.closeOverlays()
    }

    Rectangle { anchors.fill: parent; color: Qt.rgba(0.04, 0.025, 0.07, 0.88) }
    Rectangle { anchors.fill: parent; color: "transparent"; border.color: theme.line; border.width: 1 }

    // A restrained field of registration lines gives the overview a spatial
    // identity without fabricating window imagery or keeping screenshots.
    Repeater {
        model: 8
        delegate: Rectangle { required property int index; x: 52 + index * 138; y: 92; width: 1; height: parent.height - 150; color: theme.line; opacity: 0.32 }
    }
    Repeater {
        model: 5
        delegate: Rectangle { required property int index; x: 52; y: 132 + index * 112; width: parent.width - 104; height: 1; color: theme.line; opacity: 0.25 }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 48
        spacing: 24

        RowLayout {
            Layout.fillWidth: true
            Text { text: "ATLAS"; color: theme.ink; font.family: theme.displayFont; font.pixelSize: 32; font.bold: true; font.letterSpacing: 4; Layout.fillWidth: true }
            Text { text: "LIVE WORKSPACE MAP"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 11 }
            Ui.AHIconButton { theme: atlas.theme; glyph: "×"; hint: "Close atlas"; onClicked: atlas.close() }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 34

            ColumnLayout {
                Layout.preferredWidth: 204
                Layout.fillHeight: true
                spacing: 12
                Text { text: "WORKSPACES"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
                ListView {
                    id: workspaceRail
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 7
                    model: Hyprland.workspaces.values.filter(function(workspace) { return workspace.id >= 0 })
                    delegate: Item {
                        required property var modelData
                        width: workspaceRail.width
                        height: 66
                        Rectangle { anchors.fill: parent; color: modelData.id === atlas.selectedWorkspace ? theme.panelRaised : "transparent"; border.color: modelData.id === atlas.selectedWorkspace ? theme.accent : theme.line; border.width: 1 }
                        Rectangle { width: 4; anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; color: modelData.id === atlas.selectedWorkspace ? theme.accent : "transparent" }
                        Text { x: 18; y: 13; text: String(modelData.id).padStart(2, "0"); color: modelData.id === atlas.selectedWorkspace ? theme.ink : theme.muted; font.family: theme.numericFont; font.pixelSize: 20; font.bold: true }
                        Text { x: 70; y: 16; text: modelData.name && modelData.name !== String(modelData.id) ? modelData.name : "FIELD"; color: theme.ink; font.family: theme.displayFont; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width - 86 }
                        Text { x: 70; y: 37; text: (modelData.toplevels ? modelData.toplevels.values.length : 0) + " WINDOWS"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9 }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: atlas.activateWorkspace(modelData) }
                    }
                }
                Text { text: "Click a field to focus it.\nClick a window to return."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; lineHeight: 1.15 }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: theme.line }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14
                Text { text: "CURRENT FIELD"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "WORKSPACE " + String(atlas.selectedWorkspace).padStart(2, "0"); color: theme.ink; font.family: theme.displayFont; font.pixelSize: 24; font.bold: true; Layout.fillWidth: true }
                    Text { text: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "—"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 11 }
                }
                Rectangle { Layout.fillWidth: true; height: 3; color: theme.accent }
                Flickable {
                    id: windowField
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: windowColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    ColumnLayout {
                        id: windowColumn
                        width: windowField.width
                        spacing: 10
                        Repeater {
                            model: Hyprland.workspaces.values.filter(function(workspace) { return workspace.id >= 0 })
                            delegate: ColumnLayout {
                                required property var modelData
                                visible: modelData.id === atlas.selectedWorkspace
                                Layout.fillWidth: true
                                spacing: 10
                                Repeater {
                                    model: modelData.toplevels
                                    delegate: Item {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 104
                                        Rectangle { anchors.fill: parent; color: modelData.activated ? theme.panelRaised : Qt.rgba(0.08, 0.05, 0.12, 0.76); border.color: modelData.activated ? theme.accent : theme.line; border.width: 1 }
                                        Rectangle { width: 7; anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; color: modelData.activated ? theme.accent : theme.accentAlt }
                                        Text { x: 28; y: 20; text: modelData.appId || "application"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 10; font.bold: true }
                                        Text { x: 28; y: 42; text: modelData.title || "Untitled window"; color: theme.ink; font.family: theme.displayFont; font.pixelSize: 18; font.bold: true; elide: Text.ElideRight; width: parent.width - 56 }
                                        Text { x: 28; y: 74; text: modelData.activated ? "FOCUSED · ENTER" : "WINDOW · CLICK TO RETURN"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
                                        MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: atlas.activateWindow(modelData) }
                                    }
                                }
                                Text { visible: modelData.toplevels.values.length === 0; text: "An open field. Launch something or switch to another workspace."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 14; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "↑ ↓  NAVIGATE     ENTER  FOCUS     ESC  CLOSE"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11; Layout.fillWidth: true }
                    Ui.AHButton { theme: atlas.theme; text: "RETURN"; marker: "↩"; onClicked: atlas.close() }
                }
            }
        }
    }

    Keys.onEscapePressed: function(event) { atlas.close(); event.accepted = true }
}
