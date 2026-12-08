import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "./ui" as Ui

Item {
    id: mix

    required property var shell
    required property var theme

    Rectangle {
        anchors.fill: parent
        color: theme.panel
        border.color: theme.line
        border.width: 1
    }

    Rectangle { x: 28; y: 28; width: 42; height: 4; color: theme.glow; rotation: -4 }
    Rectangle { x: 76; y: 29; width: 20; height: 2; color: theme.accent; rotation: 4 }

    Flickable {
        anchors.fill: parent
        anchors.margins: 28
        anchors.topMargin: 36
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: contentColumn
            width: parent.width
            spacing: 18

            RowLayout {
                Layout.fillWidth: true
                Text { text: "MIX"; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 24; font.bold: true; Layout.fillWidth: true }
                Text { text: shell.audioAnalysisActive ? "PIPEWIRE / LISTENING" : "PIPEWIRE / QUIET"; color: shell.audioAnalysisActive ? theme.accent : theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
            }
            Text { text: "A small console for sound, not another dashboard."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true; wrapMode: Text.WordWrap }

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 140
                spacing: 22
                AHSonicField {
                    Layout.preferredWidth: 150
                    Layout.fillHeight: true
                    shell: mix.shell
                    theme: mix.theme
                    active: mix.shell.audioAnalysisActive
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Text { text: shell.audioLabel; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 22; font.bold: true }
                    Text { text: shell.audioAnalysisActive ? Math.round(shell.audioPeak * 100) + "% PEAK / OUTPUT MONITOR" : "ANALYSIS SLEEPS WHEN MIX IS CLOSED"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                    Row {
                        spacing: 8
                        Ui.AHButton { theme: mix.theme; text: "LISTENING ROOM"; marker: "◌"; tone: "selected"; onClicked: mix.shell.toggleListeningRoom() }
                        Ui.AHButton { theme: mix.theme; text: "PAVUCONTROL"; marker: "≋"; tone: "quiet"; onClicked: mix.shell.openAudioMixer() }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }

            Text { text: "OUTPUT / INPUT"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.2 }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "OUT"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 11; Layout.preferredWidth: 34 }
                Ui.AHSlider { theme: mix.theme; Layout.fillWidth: true; value: shell.audioVolume; onMoved: shell.setAudioVolume(value) }
                Ui.AHIconButton { theme: mix.theme; glyph: shell.audioSink && shell.audioSink.audio && shell.audioSink.audio.muted ? "×" : "○"; hint: "Toggle output mute"; onClicked: shell.toggleAudioMute() }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "IN"; color: theme.accentAlt; font.family: theme.numericFont; font.pixelSize: 11; Layout.preferredWidth: 34 }
                Ui.AHSlider { theme: mix.theme; Layout.fillWidth: true; value: shell.microphoneVolume; onMoved: if (shell.audioSource && shell.audioSource.audio) shell.audioSource.audio.volume = value }
                Ui.AHIconButton { theme: mix.theme; glyph: shell.audioSource && shell.audioSource.audio && shell.audioSource.audio.muted ? "×" : "○"; hint: "Toggle microphone mute"; onClicked: shell.toggleMicrophoneMute() }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "ADVANCED ROUTING"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; Layout.fillWidth: true }
                Text { text: "PAVUCONTROL"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 10 }
            }
            Column {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: "Per-application routing is available in pavucontrol."
                    color: theme.paper
                    font.family: theme.bodyFont
                    font.pixelSize: 12
                }
                Text {
                    text: "Open the advanced mixer to move or mute individual streams."
                    color: theme.muted
                    font.family: theme.bodyFont
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Ui.AHButton { theme: mix.theme; text: "NOTIFICATIONS"; marker: "◌"; Layout.fillWidth: true; onClicked: shell.openNotifications() }
                Ui.AHButton { theme: mix.theme; text: "LOCK"; marker: "—"; tone: "quiet"; Layout.preferredWidth: 110; onClicked: shell.lockSession() }
            }
        }
    }

    Text { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.rightMargin: 28; anchors.bottomMargin: 16; text: "ESC  CLOSE"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
}
