import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Networking

Item {
    id: bar

    required property var shell
    required property var theme
    required property var monitor
    property var player: shell.activePlayer

    implicitHeight: theme.barHeight
    implicitWidth: 900

    property var networkDevice: {
        var devices = Networking.devices.values
        for (var i = 0; i < devices.length; ++i) {
            if (devices[i].connected) return devices[i]
        }
        return null
    }

    Rectangle {
        anchors.fill: parent
        color: theme.panel
        border.color: theme.line
        border.width: 1
        radius: theme.radius
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 14

        Text {
            text: "AFTER HOURS"
            color: theme.accentAlt
            font.pixelSize: 13
            font.bold: true
            font.letterSpacing: 2.2
        }

        Text {
            text: monitor && monitor.name ? monitor.name : "DISPLAY"
            color: theme.muted
            font.pixelSize: 10
            font.letterSpacing: 1.2
        }

        RowLayout {
            spacing: 4
            Repeater {
                model: 10
                delegate: Rectangle {
                    required property int index
                    property int workspaceId: index + 1
                    property var workspace: {
                        var values = Hyprland.workspaces.values
                        for (var i = 0; i < values.length; ++i) {
                            if (values[i].id === workspaceId) return values[i]
                        }
                        return null
                    }
                    property bool active: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === workspaceId

                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 28
                    radius: 7
                    color: active ? theme.accent : theme.panelRaised
                    border.color: workspace && workspace.windows > 0 ? theme.accentAlt : theme.line
                    border.width: workspace && workspace.windows > 0 ? 1 : 0

                    Text {
                        anchors.centerIn: parent
                        text: parent.workspaceId
                        color: parent.active ? theme.background : theme.ink
                        font.pixelSize: 12
                        font.bold: parent.active
                    }

                    MouseArea {
                        id: workspaceMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.shell.dispatchWorkspace(parent.workspaceId)
                    }

                    ToolTip.visible: workspaceMouse.containsMouse
                    ToolTip.text: parent.workspace && parent.workspace.windows > 0
                                 ? "Workspace " + parent.workspaceId + " · " + parent.workspace.windows + " windows"
                                 : "Workspace " + parent.workspaceId
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 22
            color: theme.line
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: player ? (player.trackTitle || "Untitled") + "  /  " + (player.trackArtist || player.identity || "MPRIS") : "NO PLAYER  /  MPRIS READY"
                color: theme.ink
                font.pixelSize: 11
            }

            Text {
                text: player && player.isPlaying ? "Ⅱ" : "▶"
                color: theme.accent
                font.pixelSize: 13
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (bar.player && bar.player.canTogglePlaying) bar.player.togglePlaying()
                }
            }
        }

        Text {
            text: bar.shell.audioLabel
            color: theme.accent
            font.pixelSize: 11
        }

        Text {
            text: bar.networkLabel
            color: theme.muted
            font.pixelSize: 11
            elide: Text.ElideRight
            Layout.maximumWidth: 110
        }

        Text {
            id: clock
            text: Qt.formatDateTime(new Date(), "ddd  dd MMM   hh:mm")
            color: theme.ink
            font.pixelSize: 12
            font.bold: true
            Timer {
                interval: 1000
                repeat: true
                running: true
                onTriggered: clock.text = Qt.formatDateTime(new Date(), "ddd  dd MMM   hh:mm")
            }
        }

        Rectangle {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 7
            color: bar.shell.controlOpen ? theme.accent : theme.panelRaised
            Text { anchors.centerIn: parent; text: "◌"; color: parent.color === theme.accent ? theme.background : theme.ink; font.pixelSize: 17 }
            MouseArea { anchors.fill: parent; onClicked: bar.shell.toggleControl() }
        }

        Rectangle {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 7
            color: bar.shell.launcherOpen ? theme.accentAlt : theme.panelRaised
            Text { anchors.centerIn: parent; text: "⌕"; color: parent.color === theme.accentAlt ? theme.background : theme.ink; font.pixelSize: 17 }
            MouseArea { anchors.fill: parent; onClicked: bar.shell.toggleLauncher() }
        }
    }

    property string audioLabel: shell.audioLabel
    property string networkLabel: networkDevice ? (networkDevice.name || "network") : "offline"
}
