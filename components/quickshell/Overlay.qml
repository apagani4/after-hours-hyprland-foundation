import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Item {
    id: overlay

    required property var shell
    required property var theme
    required property var applications

    anchors.fill: parent
    focus: shell.launcherOpen

    Keys.onEscapePressed: {
        shell.closeOverlays()
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.098, 0.071, 0.141, 0.72)
        visible: shell.launcherOpen || shell.controlOpen
        MouseArea {
            anchors.fill: parent
            onClicked: overlay.shell.closeOverlays()
        }
    }

    Rectangle {
        id: launcher
        visible: shell.launcherOpen
        anchors.top: parent.top
        anchors.topMargin: 78
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(620, parent.width - 40)
        height: Math.min(520, parent.height - 110)
        color: theme.background
        border.color: theme.accentAlt
        border.width: 1
        radius: 16

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 12

            Text {
                text: "LAUNCH / FIND A PLACE TO BEGIN"
                color: theme.accentAlt
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1.8
            }

            TextField {
                id: search
                Layout.fillWidth: true
                placeholderText: "Search applications…"
                color: theme.ink
                placeholderTextColor: theme.muted
                font.pixelSize: 20
                background: Rectangle { color: theme.panelRaised; radius: 9; border.color: theme.line; border.width: 1 }
                onTextChanged: overlay.search = text
                Component.onCompleted: forceActiveFocus()
            }

            Text {
                text: "Desktop entries · live index"
                color: theme.muted
                font.pixelSize: 10
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: overlay.filteredApplications
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 54
                    color: appMouse.containsMouse ? theme.panelRaised : "transparent"
                    radius: 8
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12
                        Text { text: modelData.name; color: theme.ink; font.pixelSize: 14; Layout.fillWidth: true }
                        Text { text: modelData.genericName || modelData.id; color: theme.muted; font.pixelSize: 10 }
                    }
                    MouseArea {
                        id: appMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            modelData.execute()
                            overlay.shell.closeOverlays()
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: controls
        visible: shell.controlOpen
        anchors.top: parent.top
        anchors.topMargin: 68
        anchors.right: parent.right
        anchors.rightMargin: 18
        width: 330
        height: 300
        color: theme.background
        border.color: theme.line
        border.width: 1
        radius: 14

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 13
            Text { text: "CONTROL CENTER"; color: theme.accentAlt; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.7 }
            Text { text: shell.audioLabel; color: theme.ink; font.pixelSize: 15 }
            Slider {
                id: volume
                Layout.fillWidth: true
                from: 0
                to: 1
                value: shell.audioVolume
                onMoved: shell.setAudioVolume(value)
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: shell.networkLabel; color: theme.muted; Layout.fillWidth: true }
                Text { text: Quickshell.screens.length + " displays"; color: theme.muted }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            Text { text: "SESSION"; color: theme.muted; font.pixelSize: 10; font.letterSpacing: 1.5 }
            Text { text: "Hyprland 0.57.2  ·  " + shell.focusedWorkspaceLabel; color: theme.ink; font.pixelSize: 12 }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle { Layout.fillWidth: true; height: 34; radius: 7; color: theme.panelRaised
                    Text { anchors.centerIn: parent; text: "NOTIFICATIONS"; color: theme.ink; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; onClicked: shell.openNotifications() }
                }
                Rectangle { Layout.fillWidth: true; height: 34; radius: 7; color: theme.panelRaised
                    Text { anchors.centerIn: parent; text: "PAVUCONTROL"; color: theme.ink; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; onClicked: shell.openAudioMixer() }
                }
            }
        }
    }

    property string search: ""
    property var filteredApplications: {
        var source = overlay.applications || []
        var term = overlay.search.toLowerCase().trim()
        var out = []
        for (var i = 0; i < source.length && out.length < 12; ++i) {
            var app = source[i]
            var haystack = ((app.name || "") + " " + (app.genericName || "") + " " + (app.keywords || "")).toLowerCase()
            if (!term || haystack.indexOf(term) >= 0) out.push(app)
        }
        return out
    }
}
