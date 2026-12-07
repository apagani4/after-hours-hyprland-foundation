import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: overlay
    required property var shell
    required property var theme
    required property var applications
    property string search: ""
    property int selectedIndex: 0
    property var filteredApplications: {
        var source = overlay.applications || []
        var term = overlay.search.toLowerCase().trim()
        var out = []
        for (var i = 0; i < source.length && out.length < 14; ++i) {
            var app = source[i]
            var haystack = ((app.name || "") + " " + (app.genericName || "") + " " + (app.keywords || "")).toLowerCase()
            if (!term || haystack.indexOf(term) >= 0) out.push(app)
        }
        return out
    }

    function launchSelected() {
        if (filteredApplications.length > 0 && selectedIndex < filteredApplications.length) {
            filteredApplications[selectedIndex].execute()
            shell.closeOverlays()
        }
    }

    focus: shell.launcherOpen || shell.controlOpen
    Keys.onEscapePressed: { shell.closeOverlays(); event.accepted = true }

    // Do not veil the whole monitor. The panel and focus state carry the
    // interaction; the environmental composition remains visible.
    MouseArea { anchors.fill: parent; onClicked: overlay.shell.closeOverlays() }

    Rectangle {
        id: launcher
        visible: shell.launcherOpen
        color: theme.panel
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 76
        anchors.leftMargin: 54
        width: Math.min(820, parent.width - 108)
        height: Math.min(640, parent.height - 98)

        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; color: theme.accent }
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; height: 1; color: theme.hairline }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            anchors.leftMargin: 34
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                Text { text: "INDEX"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 18; font.bold: true; Layout.fillWidth: true }
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
            Text {
                text: "Find a place to begin."
                color: theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 12
            }
            TextField {
                id: search
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                placeholderText: "Search applications"
                color: theme.ink
                placeholderTextColor: theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 19
                leftPadding: 16
                background: Rectangle { color: theme.darkPlum; border.color: theme.accentAlt; border.width: 1; radius: theme.radius }
                onTextChanged: { overlay.search = text; overlay.selectedIndex = 0 }
                Keys.onDownPressed: { overlay.selectedIndex = Math.min(overlay.selectedIndex + 1, overlay.filteredApplications.length - 1); event.accepted = true }
                Keys.onUpPressed: { overlay.selectedIndex = Math.max(overlay.selectedIndex - 1, 0); event.accepted = true }
                Keys.onReturnPressed: { overlay.launchSelected(); event.accepted = true }
                Component.onCompleted: forceActiveFocus()
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "APPLICATIONS"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; Layout.fillWidth: true }
                Text { text: overlay.filteredApplications.length + " AVAILABLE"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
            ListView {
                id: results
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: overlay.filteredApplications
                currentIndex: overlay.selectedIndex
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 54
                    color: index === overlay.selectedIndex ? theme.panelRaised : "transparent"
                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: index === overlay.selectedIndex ? 4 : 1; color: theme.accent }
                    IconImage {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        source: modelData.icon ? Quickshell.iconPath(modelData.icon) : ""
                        opacity: status === Image.Ready ? 1 : 0
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 60
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name
                        color: theme.ink
                        font.family: "Noto Sans"
                        font.pixelSize: 14
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.genericName || modelData.id
                        color: theme.muted
                        font.family: "Noto Sans Mono"
                        font.pixelSize: 10
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: overlay.selectedIndex = index
                        onClicked: { modelData.execute(); overlay.shell.closeOverlays() }
                    }
                }
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Beginning)
            }
            Text { text: "↑ ↓  MOVE     ENTER  OPEN"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
        }
    }

    Rectangle {
        id: controls
        visible: shell.controlOpen
        color: theme.panel
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 70
        anchors.rightMargin: 34
        width: Math.min(470, parent.width - 68)
        height: Math.min(610, parent.height - 86)

        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; color: theme.glow }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            anchors.leftMargin: 34
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                Text { text: "MIX"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 18; font.bold: true; Layout.fillWidth: true }
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
            Text { text: "Sound, attention, and the room."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 12 }

            RowLayout {
                Layout.fillWidth: true
                Text { text: shell.audioSink && shell.audioSink.audio && shell.audioSink.audio.muted ? "MUTED" : "OUTPUT"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; Layout.fillWidth: true }
                Text { text: shell.audioLabel; color: theme.paper; font.family: "Noto Sans Mono"; font.pixelSize: 18; font.bold: true }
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
                handle: Rectangle { x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width); y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2; width: 14; height: 22; color: theme.paper; border.color: theme.coral; border.width: 2; radius: 1 }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    color: "transparent"
                    border.color: theme.line
                    border.width: 1
                    Text { anchors.centerIn: parent; text: shell.audioSink && shell.audioSink.audio && shell.audioSink.audio.muted ? "UNMUTE OUTPUT" : "MUTE OUTPUT"; color: theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shell.toggleAudioMute() }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    color: "transparent"
                    border.color: theme.line
                    border.width: 1
                    Text { anchors.centerIn: parent; text: shell.audioSource && shell.audioSource.audio && shell.audioSource.audio.muted ? "UNMUTE MIC" : "MUTE MIC"; color: theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shell.toggleMicrophoneMute() }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            RowLayout {
                Layout.fillWidth: true
                spacing: 18
                Column {
                    Layout.fillWidth: true
                    Text { text: "NETWORK"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    Text { text: shell.networkLabel; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 14 }
                }
                Column {
                    Layout.fillWidth: true
                    Text { text: "DISPLAYS"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    Text { text: Quickshell.screens.length + " ACTIVE"; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 14 }
                }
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
                    Text { anchors.centerIn: parent; text: "AUDIO DEVICES"; color: theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shell.openAudioMixer() }
                }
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
                    Text { anchors.centerIn: parent; text: "LOCK SESSION"; color: theme.ink; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shell.lockSession() }
                }
                Text { text: shell.focusedWorkspaceLabel; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
            }
        }
    }
}
