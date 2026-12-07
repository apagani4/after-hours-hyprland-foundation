import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland

Item {
    id: bar

    required property var shell
    required property var theme
    required property var monitor
    required property string study

    function workspaceWindows(id) {
        var values = Hyprland.workspaces.values
        for (var i = 0; i < values.length; ++i) {
            if (values[i].id === id) return values[i].windows || 0
        }
        return 0
    }

    Component {
        id: workspaceNumber
        Item {
            required property int index
            property int workspaceId: index + 1
            property bool active: bar.monitor && bar.monitor.activeWorkspace
                && bar.monitor.activeWorkspace.id === workspaceId
            property int windows: bar.workspaceWindows(workspaceId)

            width: bar.study === "ledger" ? 31 : 24
            height: bar.study === "ledger" ? 43 : 32

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: bar.study === "ledger" ? 2 : 1
                text: String(parent.workspaceId).padStart(2, "0")
                color: parent.active ? bar.theme.glow : bar.theme.muted
                font.family: "Noto Sans Mono"
                font.pixelSize: bar.study === "ledger" ? 12 : 11
                font.bold: parent.active
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: parent.active ? (bar.study === "ledger" ? 27 : 20) : parent.windows > 0 ? 7 : 2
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

    Loader {
        anchors.fill: parent
        sourceComponent: bar.study === "rail" ? railComposition
                       : bar.study === "corner" ? cornerComposition
                       : ledgerComposition
    }

    Component {
        id: ledgerComposition
        Item {
            Rectangle { x: bar.theme.barInsetX; y: bar.theme.barInsetTop; width: 3; height: bar.theme.barContentHeight; color: bar.theme.accent }
            Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; height: 1; color: bar.theme.hairline }
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.leftMargin: bar.theme.barInsetX + 14
                anchors.rightMargin: bar.theme.barInsetX
                anchors.topMargin: bar.theme.barInsetTop
                anchors.bottomMargin: 6
                spacing: 22

                Column {
                    Layout.preferredWidth: 190
                    spacing: 3
                    Text { text: "AFTER / HOURS"; color: bar.theme.accentAlt; font.family: "Noto Sans"; font.pixelSize: 15; font.bold: true; font.letterSpacing: 2.1 }
                    Text { text: "NIGHT DESK  ·  " + (bar.monitor && bar.monitor.name ? bar.monitor.name : "DISPLAY"); color: bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 10; font.letterSpacing: 1.0 }
                }
                Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 38; color: bar.theme.line }
                Column {
                    Layout.preferredWidth: 42
                    spacing: -1
                    Text { text: bar.monitor && bar.monitor.activeWorkspace ? String(bar.monitor.activeWorkspace.id).padStart(2, "0") : "—"; color: bar.theme.glow; font.family: "Noto Sans Mono"; font.pixelSize: 28; font.bold: true }
                    Text { text: "FOCUS"; color: bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 9; font.letterSpacing: 1.3 }
                }
                Row {
                    Layout.preferredWidth: 330
                    spacing: 2
                    Repeater { model: 10; delegate: workspaceNumber }
                }
                Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 38; color: bar.theme.line }
                Item { Layout.fillWidth: true }
                Column {
                    Layout.preferredWidth: 230
                    spacing: 3
                    Text { width: parent.width; text: bar.shell.activePlayer ? (bar.shell.activePlayer.trackTitle || "Untitled") : "QUIET / READY"; color: bar.shell.activePlayer ? bar.theme.ink : bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 13; font.bold: !!bar.shell.activePlayer; elide: Text.ElideRight }
                    Text { width: parent.width; text: bar.shell.activePlayer ? (bar.shell.activePlayer.trackArtist || bar.shell.activePlayer.identity || "MPRIS") : "MEDIA  /  MPRIS"; color: bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 10; elide: Text.ElideRight }
                    Text {
                        text: bar.shell.activePlayer ? (bar.shell.activePlayer.isPlaying ? "PAUSE" : "PLAY") : ""
                        color: bar.theme.accent
                        font.family: "Noto Sans"
                        font.pixelSize: 9
                        font.bold: true
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: if (bar.shell.activePlayer && bar.shell.activePlayer.canTogglePlaying) bar.shell.activePlayer.togglePlaying() }
                    }
                }
                Column {
                    Layout.preferredWidth: 180
                    spacing: 3
                    Text { text: bar.shell.clockTick >= 0 ? Qt.formatDateTime(new Date(), "hh:mm  ·  ddd  dd MMM") : ""; color: bar.theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 13; font.bold: true }
                    Text { text: bar.shell.audioLabel + "   /   " + bar.shell.networkLabel; color: bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 10; elide: Text.ElideRight }
                }
                Text { text: "FIND"; color: bar.shell.launcherOpen ? bar.theme.accent : bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; font.bold: bar.shell.launcherOpen; MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: bar.shell.toggleLauncher() } }
                Text { text: "MIX"; color: bar.shell.controlOpen ? bar.theme.accent : bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; font.bold: bar.shell.controlOpen; MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: bar.shell.toggleControl() } }
            }
        }
    }

    Component {
        id: railComposition
        Item {
            Rectangle { anchors.fill: parent; color: bar.theme.panel; border.color: bar.theme.line; border.width: 1 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 18; text: "A / H"; color: bar.theme.accentAlt; font.pixelSize: 12; font.bold: true; rotation: -90 }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 58; width: 24; height: 1; color: bar.theme.hairline }
            Column { anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.verticalCenter; spacing: 7; Repeater { model: 10; delegate: workspaceNumber } }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 18
                spacing: 12
                Text { text: bar.shell.audioLabel.replace(" ", "\n"); color: bar.theme.muted; font.pixelSize: 9; horizontalAlignment: Text.AlignHCenter; width: 48 }
                Text { text: "FIND"; color: bar.theme.accent; font.pixelSize: 9; rotation: -90; MouseArea { anchors.fill: parent; onClicked: bar.shell.toggleLauncher() } }
                Text { text: "MIX"; color: bar.theme.muted; font.pixelSize: 9; rotation: -90; MouseArea { anchors.fill: parent; onClicked: bar.shell.toggleControl() } }
            }
        }
    }

    Component {
        id: cornerComposition
        Item {
            Rectangle { anchors.fill: parent; color: bar.theme.panel; border.color: bar.theme.line; border.width: 1; radius: 6 }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12
                Column {
                    Layout.preferredWidth: 88
                    Text { text: "A / H"; color: bar.theme.accentAlt; font.pixelSize: 12; font.bold: true; font.letterSpacing: 1.4 }
                    Text { text: "AFTER HOURS"; color: bar.theme.muted; font.pixelSize: 8; font.letterSpacing: 1.0 }
                }
                Row { Layout.fillWidth: true; spacing: 2; Repeater { model: 10; delegate: workspaceNumber } }
                Column {
                    Layout.preferredWidth: 86
                    Text { text: bar.shell.clockTick >= 0 ? Qt.formatTime(new Date(), "hh:mm") : ""; color: bar.theme.ink; font.pixelSize: 14; font.bold: true }
                    Text { text: bar.shell.audioLabel; color: bar.theme.muted; font.pixelSize: 9 }
                }
                Text { text: "⌕"; color: bar.theme.accent; font.pixelSize: 18; MouseArea { anchors.fill: parent; onClicked: bar.shell.toggleLauncher() } }
            }
        }
    }
}
