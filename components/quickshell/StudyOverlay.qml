import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Item {
    id: overlay

    required property var shell
    required property var theme
    required property var applications
    required property string study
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

    focus: shell.launcherOpen || shell.controlOpen
    Keys.onEscapePressed: { shell.closeOverlays(); event.accepted = true }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.071, 0.055, 0.114, 0.78)
        MouseArea { anchors.fill: parent; onClicked: overlay.shell.closeOverlays() }
    }

    Rectangle {
        id: launcher
        visible: shell.launcherOpen
        color: theme.background
        border.color: theme.accentAlt
        border.width: 1
        radius: study === "rail" ? 0 : theme.radius
        anchors.top: study === "corner" ? undefined : parent.top
        anchors.bottom: study === "rail" || study === "corner" ? parent.bottom : undefined
        anchors.left: study === "rail" || study === "corner" ? parent.left : undefined
        anchors.horizontalCenter: study === "ledger" ? parent.horizontalCenter : undefined
        anchors.topMargin: study === "corner" ? 0 : study === "rail" ? 34 : 78
        anchors.bottomMargin: study === "rail" ? 34 : study === "corner" ? 108 : 0
        anchors.leftMargin: study === "corner" ? 18 : 0
        width: study === "rail" ? 600 : study === "corner" ? Math.min(650, parent.width - 420) : Math.min(650, parent.width - 80)
        height: study === "corner" ? 420 : study === "rail" ? parent.height - 68 : Math.min(520, parent.height - 110)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: study === "rail" ? 28 : 22
            spacing: 12
            Text { text: study === "rail" ? "FIND / INDEX" : "FIND A PLACE TO BEGIN"; color: theme.accentAlt; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.8 }
            TextField {
                id: search
                Layout.fillWidth: true
                placeholderText: "Search applications…"
                color: theme.ink
                placeholderTextColor: theme.muted
                font.pixelSize: 19
                background: Rectangle { color: theme.panelRaised; radius: 4; border.color: theme.line; border.width: 1 }
                onTextChanged: overlay.search = text
                Component.onCompleted: forceActiveFocus()
            }
            Text { text: "DESKTOP ENTRIES  /  LIVE INDEX"; color: theme.muted; font.pixelSize: 9; font.letterSpacing: 1.0 }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: overlay.filteredApplications
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 48
                    color: appMouse.containsMouse ? theme.panelRaised : "transparent"
                    Rectangle { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; width: appMouse.containsMouse ? 3 : 1; height: 22; color: theme.accent }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        Text { text: modelData.name; color: theme.ink; font.pixelSize: 13; Layout.fillWidth: true }
                        Text { text: modelData.genericName || modelData.id; color: theme.muted; font.pixelSize: 9 }
                    }
                    MouseArea {
                        id: appMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { modelData.execute(); overlay.shell.closeOverlays() }
                    }
                }
            }
        }
    }

    Rectangle {
        id: controls
        visible: shell.controlOpen
        color: theme.panel
        border.color: theme.line
        border.width: 1
        radius: theme.radius
        anchors.top: study === "corner" ? undefined : parent.top
        anchors.bottom: study === "corner" ? parent.bottom : undefined
        anchors.right: parent.right
        anchors.topMargin: 68
        anchors.bottomMargin: 108
        anchors.rightMargin: study === "rail" ? 30 : 18
        width: study === "rail" ? 360 : 330
        height: study === "corner" ? 390 : 300

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 13
            Text { text: "CONTROL / SIGNAL"; color: theme.accentAlt; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.7 }
            Text { text: shell.audioLabel; color: theme.ink; font.pixelSize: 15 }
            Slider { Layout.fillWidth: true; from: 0; to: 1; value: shell.audioVolume; onMoved: shell.setAudioVolume(value) }
            RowLayout {
                Layout.fillWidth: true
                Text { text: shell.networkLabel; color: theme.muted; Layout.fillWidth: true }
                Text { text: Quickshell.screens.length + " displays"; color: theme.muted }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            Text { text: "SESSION"; color: theme.muted; font.pixelSize: 9; font.letterSpacing: 1.5 }
            Text { text: "Hyprland 0.57.2  ·  " + shell.focusedWorkspaceLabel; color: theme.ink; font.pixelSize: 12 }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true
                    height: 34
                    radius: 4
                    color: theme.panelRaised
                    Text { anchors.centerIn: parent; text: "NOTIFICATIONS"; color: theme.ink; font.pixelSize: 9 }
                    MouseArea { anchors.fill: parent; onClicked: shell.openNotifications() }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 34
                    radius: 4
                    color: theme.panelRaised
                    Text { anchors.centerIn: parent; text: "PAVUCONTROL"; color: theme.ink; font.pixelSize: 9 }
                    MouseArea { anchors.fill: parent; onClicked: shell.openAudioMixer() }
                }
            }
        }
    }
}
