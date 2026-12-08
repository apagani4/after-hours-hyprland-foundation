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
    property bool motionEnabled: !theme || theme.motionEnabled

    property var filteredApplications: {
        var source = overlay.applications || []
        var term = overlay.search.toLowerCase().trim()
        var ranked = []
        for (var i = 0; i < source.length; ++i) {
            var app = source[i]
            var name = (app.name || "").toLowerCase()
            var generic = (app.genericName || "").toLowerCase()
            var rawKeywords = app.keywords || ""
            var keywords = (rawKeywords instanceof Array ? rawKeywords.join(" ") : String(rawKeywords)).toLowerCase()
            var haystack = name + " " + generic + " " + keywords
            if (!term || haystack.indexOf(term) >= 0) {
                var score = 0
                if (term && name.indexOf(term) === 0) score += 30
                else if (term && name.indexOf(term) >= 0) score += 20
                else if (term && generic.indexOf(term) >= 0) score += 10
                ranked.push({ app: app, score: score })
            }
        }
        ranked.sort(function(a, b) {
            if (a.score !== b.score) return b.score - a.score
            return (a.app.name || "").localeCompare(b.app.name || "")
        })
        var out = []
        for (var j = 0; j < ranked.length && out.length < 14; ++j) out.push(ranked[j].app)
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
    MouseArea { anchors.fill: parent; onClicked: overlay.shell.closeOverlays() }

    Rectangle {
        id: launcher
        visible: shell.launcherOpen
        opacity: shell.launcherOpen ? 1 : 0
        scale: shell.launcherOpen ? 1 : 0.985
        color: theme.panel
        radius: 9
        border.color: theme.line
        border.width: 1
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 76
        anchors.leftMargin: 48
        width: Math.min(780, parent.width - 96)
        height: Math.min(700, parent.height - 98)
        Behavior on opacity { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration * 0.8; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration; easing.type: Easing.OutCubic } }

        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; color: theme.accent; radius: 2 }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            anchors.leftMargin: 34
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                Text { text: "INDEX"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 20; font.bold: true; Layout.fillWidth: true }
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
            }
            Text { text: "Search by name, description, or keyword."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 13 }
            TextField {
                id: search
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                placeholderText: "Search applications"
                color: theme.ink
                placeholderTextColor: theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 19
                leftPadding: 16
                background: Rectangle { color: theme.darkPlum; border.color: theme.accentAlt; border.width: 1; radius: 6 }
                onTextChanged: { overlay.search = text; overlay.selectedIndex = 0 }
                Keys.onDownPressed: { overlay.selectedIndex = Math.min(overlay.selectedIndex + 1, overlay.filteredApplications.length - 1); event.accepted = true }
                Keys.onUpPressed: { overlay.selectedIndex = Math.max(overlay.selectedIndex - 1, 0); event.accepted = true }
                Keys.onReturnPressed: { overlay.launchSelected(); event.accepted = true }
                Component.onCompleted: forceActiveFocus()
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "APPLICATIONS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; Layout.fillWidth: true }
                Text { text: overlay.filteredApplications.length + " RESULTS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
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
                    property string iconSource: modelData.icon && Quickshell.hasThemeIcon(modelData.icon)
                        ? Quickshell.iconPath(modelData.icon) : ""
                    width: ListView.view.width
                    height: 58
                    radius: 5
                    color: index === overlay.selectedIndex ? theme.panelRaised : "transparent"
                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: index === overlay.selectedIndex ? 4 : 1; color: theme.accent; radius: 2 }
                    IconImage {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        source: parent.iconSource
                        visible: parent.iconSource.length > 0
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "·"
                        color: theme.accent
                        font.family: "Noto Sans"
                        font.pixelSize: 26
                        visible: parent.iconSource.length === 0
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 64
                        anchors.right: parent.right
                        anchors.rightMargin: 170
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name
                        color: theme.ink
                        font.family: "Noto Sans"
                        font.pixelSize: 15
                        elide: Text.ElideRight
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.genericName || modelData.id
                        color: theme.muted
                        font.family: "Noto Sans"
                        font.pixelSize: 11
                        elide: Text.ElideLeft
                        width: 145
                        horizontalAlignment: Text.AlignRight
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: overlay.selectedIndex = index
                        onClicked: { modelData.execute(); overlay.shell.closeOverlays() }
                    }
                }
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Beginning)
            }
            Text { text: "↑ ↓  MOVE     ENTER  OPEN"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
        }
    }

    Rectangle {
        id: controls
        visible: shell.controlOpen
        opacity: shell.controlOpen ? 1 : 0
        scale: shell.controlOpen ? 1 : 0.985
        color: theme.panel
        radius: 9
        border.color: theme.line
        border.width: 1
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 70
        anchors.rightMargin: 28
        width: Math.min(500, parent.width - 56)
        height: Math.min(650, parent.height - 86)
        Behavior on opacity { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration * 0.8; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration; easing.type: Easing.OutCubic } }

        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; color: theme.glow; radius: 2 }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            anchors.leftMargin: 34
            spacing: 15
            RowLayout {
                Layout.fillWidth: true
                Text { text: "MIX"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 20; font.bold: true; Layout.fillWidth: true }
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
            }
            Text { text: "Sound and attention, in one place."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 13 }

            RowLayout {
                Layout.fillWidth: true
                Text { text: shell.audioSink && shell.audioSink.audio && shell.audioSink.audio.muted ? "OUTPUT MUTED" : "OUTPUT"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; Layout.fillWidth: true }
                Text { text: shell.audioLabel; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 19; font.bold: true }
            }
            Slider {
                id: volumeSlider
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                from: 0
                to: 1
                value: shell.audioVolume
                onMoved: shell.setAudioVolume(value)
                background: Item {
                    x: volumeSlider.leftPadding
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    width: volumeSlider.availableWidth
                    height: 8
                    Rectangle { anchors.fill: parent; color: theme.darkPlum; radius: 4 }
                    Rectangle { width: parent.width * volumeSlider.visualPosition; height: parent.height; color: theme.coral; radius: 4 }
                }
                handle: Rectangle { x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width); y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2; width: 14; height: 24; color: theme.paper; border.color: theme.coral; border.width: 2; radius: 2 }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    Layout.fillWidth: true
                    height: 40
                    color: shell.audioSink && shell.audioSink.audio && shell.audioSink.audio.muted ? theme.panelRaised : "transparent"
                    border.color: theme.line
                    border.width: 1
                    radius: 4
                    Text { anchors.centerIn: parent; text: shell.audioSink && shell.audioSink.audio && shell.audioSink.audio.muted ? "UNMUTE OUTPUT" : "MUTE OUTPUT"; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; onClicked: shell.toggleAudioMute() }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 40
                    color: shell.audioSource && shell.audioSource.audio && shell.audioSource.audio.muted ? theme.panelRaised : "transparent"
                    border.color: theme.line
                    border.width: 1
                    radius: 4
                    Text { anchors.centerIn: parent; text: shell.audioSource && shell.audioSource.audio && shell.audioSource.audio.muted ? "UNMUTE MIC" : "MUTE MIC"; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; onClicked: shell.toggleMicrophoneMute() }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            RowLayout {
                Layout.fillWidth: true
                Column {
                    Layout.fillWidth: true
                    Text { text: "NETWORK"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
                    Text { text: shell.networkLabel; color: shell.networkConnected ? theme.paper : theme.accent; font.family: "Noto Sans"; font.pixelSize: 15; font.bold: true }
                }
                Column {
                    Layout.fillWidth: true
                    Text { text: "DISPLAYS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
                    Text { text: Quickshell.screens.length + " ACTIVE"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 15; font.bold: true }
                }
            }
            Text { text: shell.activePlayer ? "Playing · " + (shell.activePlayer.trackTitle || "Untitled") : "No media session"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    Layout.fillWidth: true
                    height: 42
                    color: "transparent"
                    border.color: theme.line
                    border.width: 1
                    radius: 4
                    Text { anchors.centerIn: parent; text: "NOTIFICATIONS"; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; onClicked: shell.openNotifications() }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 42
                    color: "transparent"
                    border.color: theme.line
                    border.width: 1
                    radius: 4
                    Text { anchors.centerIn: parent; text: "AUDIO DEVICES"; color: theme.ink; font.family: "Noto Sans"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; onClicked: shell.openAudioMixer() }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                height: 44
                color: theme.accent
                radius: 4
                Text { anchors.centerIn: parent; text: "LOCK SESSION"; color: theme.inkDeep; font.family: "Noto Sans"; font.pixelSize: 11; font.bold: true }
                MouseArea { anchors.fill: parent; onClicked: shell.lockSession() }
            }
        }
    }
}
