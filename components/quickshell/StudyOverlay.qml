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

    Rectangle { anchors.fill: parent; color: overlay.theme.overlayDim; MouseArea { anchors.fill: parent; onClicked: overlay.shell.closeOverlays() } }

    Rectangle {
        id: launcher
        visible: shell.launcherOpen
        color: theme.panel
        border.color: theme.line
        border.width: 1
        radius: 2
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 94
        anchors.leftMargin: Math.max(36, parent.width * 0.13)
        width: Math.min(780, parent.width - 180)
        height: Math.min(600, parent.height - 132)
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 4; color: theme.accent }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            anchors.leftMargin: 34
            spacing: 15
            RowLayout {
                Layout.fillWidth: true
                Text { text: "FIND / INDEX"; color: theme.accentAlt; font.family: "Noto Sans"; font.pixelSize: 13; font.bold: true; font.letterSpacing: 1.8; Layout.fillWidth: true }
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
            TextField {
                id: search
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                placeholderText: "Search applications…"
                color: theme.ink
                placeholderTextColor: theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 21
                leftPadding: 18
                background: Rectangle { color: theme.darkPlum; border.color: theme.accentAlt; border.width: 1; radius: 2 }
                onTextChanged: overlay.search = text
                Component.onCompleted: forceActiveFocus()
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "DESKTOP ENTRIES"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.0; Layout.fillWidth: true }
                Text { text: overlay.filteredApplications.length + " AVAILABLE"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 1
                model: overlay.filteredApplications
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 54
                    color: appMouse.containsMouse ? theme.panelRaised : "transparent"
                    Rectangle { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; width: appMouse.containsMouse ? 4 : 1; height: 28; color: theme.accent }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 14
                        Text { text: modelData.name; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 14; Layout.fillWidth: true }
                        Text { text: modelData.genericName || modelData.id; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10 }
                    }
                    MouseArea { id: appMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { modelData.execute(); overlay.shell.closeOverlays() } }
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
        radius: 2
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 90
        anchors.rightMargin: 42
        width: Math.min(500, parent.width - 84)
        height: Math.min(540, parent.height - 122)
        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 4; color: theme.glow }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 30
            anchors.leftMargin: 38
            spacing: 18
            RowLayout {
                Layout.fillWidth: true
                Column {
                    Layout.fillWidth: true
                    Text { text: "CONTROL ROOM"; color: theme.accentAlt; font.family: "Noto Sans"; font.pixelSize: 13; font.bold: true; font.letterSpacing: 1.8 }
                    Text { text: "SIGNAL / SESSION / OUTPUT"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 0.8 }
                }
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            RowLayout {
                Layout.fillWidth: true
                Column {
                    Layout.fillWidth: true
                    Text { text: "OUTPUT"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.0 }
                    Text { text: shell.audioLabel; color: theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 22; font.bold: true }
                }
                Text { text: "PIPEWIRE"; color: theme.accent; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
            Slider {
                id: volumeSlider
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                from: 0
                to: 1
                value: shell.audioVolume
                onMoved: shell.setAudioVolume(value)
                background: Item {
                    x: volumeSlider.leftPadding
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: volumeSlider.availableWidth
                    height: 8
                    Rectangle { anchors.fill: parent; color: theme.darkPlum }
                    Rectangle { width: parent.width * volumeSlider.visualPosition; height: parent.height; color: theme.coral }
                    Rectangle { x: parent.width * volumeSlider.visualPosition; width: 2; height: parent.height; color: theme.gold }
                }
                handle: Rectangle {
                    x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: 14
                    height: 22
                    color: theme.paper
                    border.color: theme.coral
                    border.width: 2
                    radius: 1
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 18
                Column {
                    Layout.fillWidth: true
                    Text { text: "NETWORK"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.0 }
                    Text { text: shell.networkLabel; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 14 }
                }
                Column {
                    Layout.fillWidth: true
                    Text { text: "DISPLAYS"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.0 }
                    Text { text: Quickshell.screens.length + " ACTIVE"; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 14 }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            Column {
                Layout.fillWidth: true
                spacing: 5
                Text { text: "SESSION"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.0 }
                Text { text: "HYPRLAND 0.57.2  ·  " + shell.focusedWorkspaceLabel; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 14 }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    Layout.fillWidth: true
                    height: 42
                    color: "transparent"
                    border.color: theme.line
                    border.width: 1
                    Text { anchors.centerIn: parent; text: "NOTIFICATIONS"; color: theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shell.openNotifications() }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 42
                    color: "transparent"
                    border.color: theme.line
                    border.width: 1
                    Text { anchors.centerIn: parent; text: "PAVUCONTROL"; color: theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shell.openAudioMixer() }
                }
            }
        }
    }
}
