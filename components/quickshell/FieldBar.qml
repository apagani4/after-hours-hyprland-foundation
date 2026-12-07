import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland

Item {
    id: bar

    required property var shell
    required property var theme
    required property var monitor

    function workspaceWindows(id) {
        var values = Hyprland.workspaces.values
        for (var i = 0; i < values.length; ++i) {
            if (values[i].id === id) return values[i].windows || 0
        }
        return 0
    }

    property bool focused: shell.activeMonitorName
        && monitor && monitor.name === shell.activeMonitorName

    Rectangle {
        anchors.fill: parent
        color: bar.theme.panel
    }

    // Two offset marks act as a registration point, not a logo.
    Rectangle {
        x: bar.theme.barInsetX
        y: 13
        width: 5
        height: 29
        color: bar.theme.accent
        rotation: -7
    }
    Rectangle {
        x: bar.theme.barInsetX + 8
        y: 15
        width: 2
        height: 25
        color: bar.theme.glow
        rotation: 7
        opacity: 0.75
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: bar.theme.hairline
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: bar.theme.barInsetX + 28
        anchors.rightMargin: bar.theme.barInsetX
        anchors.topMargin: 7
        anchors.bottomMargin: 7
        spacing: 18

        Row {
            Layout.preferredWidth: 296
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            Repeater {
                model: 10
                delegate: Item {
                    required property int index
                    property int workspaceId: index + 1
                    property bool active: bar.monitor && bar.monitor.activeWorkspace
                        && bar.monitor.activeWorkspace.id === workspaceId
                    property int windows: bar.workspaceWindows(workspaceId)
                    width: 27
                    height: 38

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 2
                        text: String(parent.workspaceId).padStart(2, "0")
                        color: parent.active ? bar.theme.paper : bar.theme.muted
                        font.family: "Noto Sans Mono"
                        font.pixelSize: 12
                        font.bold: parent.active
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: parent.active ? 22 : parent.windows > 0 ? 6 : 2
                        height: parent.active ? 3 : 1
                        color: parent.active ? bar.theme.accent : parent.windows > 0 ? bar.theme.accentAlt : bar.theme.line
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.shell.dispatchWorkspace(parent.workspaceId)
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 28
            color: bar.theme.line
        }

        Column {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                text: bar.shell.activePlayer
                    ? (bar.shell.activePlayer.trackTitle || "Untitled")
                    : (bar.focused ? "READY / FOCUSED" : "QUIET / SECONDARY")
                color: bar.shell.activePlayer ? bar.theme.paper : bar.theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 13
                font.bold: !!bar.shell.activePlayer
                elide: Text.ElideRight
                width: parent.width
            }
            Text {
                text: bar.shell.activePlayer
                    ? (bar.shell.activePlayer.trackArtist || bar.shell.activePlayer.identity || "MPRIS")
                    : (bar.monitor && bar.monitor.name ? bar.monitor.name : "DISPLAY")
                color: bar.theme.muted
                font.family: "Noto Sans Mono"
                font.pixelSize: 10
                elide: Text.ElideRight
                width: parent.width
            }
        }

        Column {
            Layout.preferredWidth: 166
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                anchors.right: parent.right
                text: bar.shell.clockTick >= 0 ? Qt.formatTime(new Date(), "hh:mm") : ""
                color: bar.theme.paper
                font.family: "Noto Sans Mono"
                font.pixelSize: 16
                font.bold: true
            }
            Text {
                anchors.right: parent.right
                text: bar.shell.audioLabel + "  /  " + bar.shell.networkLabel
                color: bar.theme.muted
                font.family: "Noto Sans Mono"
                font.pixelSize: 9
                elide: Text.ElideLeft
                width: parent.width
            }
        }

        Row {
            visible: bar.focused
            Layout.preferredWidth: 88
            Layout.alignment: Qt.AlignVCenter
            spacing: 14
            Text {
                text: "FIND"
                color: bar.shell.launcherOpen ? bar.theme.accent : bar.theme.muted
                font.family: "Noto Sans Mono"
                font.pixelSize: 10
                font.bold: bar.shell.launcherOpen
                MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: bar.shell.toggleLauncher() }
            }
            Text {
                text: "MIX"
                color: bar.shell.controlOpen ? bar.theme.glow : bar.theme.muted
                font.family: "Noto Sans Mono"
                font.pixelSize: 10
                font.bold: bar.shell.controlOpen
                MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: bar.shell.toggleControl() }
            }
        }
    }
}
