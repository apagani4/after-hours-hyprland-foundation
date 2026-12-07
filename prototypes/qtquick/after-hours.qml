import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "tokens.js" as Tokens

Window {
    id: root
    width: 1920
    height: 1080
    visible: true
    color: theme.bg
    title: "After Hours — QtQuick exploration"

    property string variant: "A"
    property var theme: Tokens.palettes[variant] || Tokens.palettes.A
    property int activeWorkspace: 2
    property bool controlOpen: true
    property bool launcherOpen: false
    property real motion: 0

    function chooseVariant() {
        var args = Qt.application.arguments
        for (var i = 0; i < args.length - 1; ++i) {
            if (args[i] === "--variant") variant = args[i + 1]
        }
    }
    Component.onCompleted: chooseVariant()

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: clock.text = Qt.formatDateTime(new Date(), "ddd  dd MMM   hh:mm")
    }

    Rectangle { anchors.fill: parent; color: theme.bg }

    // Controlled motion: one slow atmospheric element, paused with the UI.
    Rectangle {
        id: atmosphere
        width: 520; height: 520; radius: width / 2
        x: 1130 + Math.sin(root.motion) * 55; y: 180 + Math.cos(root.motion * 0.7) * 28
        color: theme.glow; opacity: 0.10
        layer.enabled: true
        NumberAnimation { target: root; property: "motion"; from: 0; to: Math.PI * 2; duration: 18000; loops: Animation.Infinite; running: true }
    }

    Rectangle {
        id: topBar
        x: Tokens.geometry.edge; y: 24; width: root.width - Tokens.geometry.edge * 2; height: Tokens.geometry.barHeight
        radius: Tokens.geometry.radius; color: theme.panel; border.color: theme.line; border.width: 1
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18; spacing: 18
            Text { text: "AFTER HOURS"; color: theme.accent2; font.pixelSize: 16; font.letterSpacing: 3; font.bold: true }
            Text { text: "FIELD NOTES  /  " + theme.name.toUpperCase(); color: theme.muted; font.pixelSize: 11; Layout.fillWidth: true }
            Text { id: clock; text: Qt.formatDateTime(new Date(), "ddd  dd MMM   hh:mm"); color: theme.ink; font.pixelSize: 15 }
            Text { text: "◉  online"; color: theme.accent; font.pixelSize: 12 }
        }
    }

    Rectangle {
        id: leftRail
        x: Tokens.geometry.edge; y: 104; width: 330; height: root.height - 134
        radius: Tokens.geometry.radius; color: theme.panel; border.color: theme.line; border.width: 1
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 20; spacing: 18
            Text { text: "WORKSPACES"; color: theme.muted; font.pixelSize: 11; font.letterSpacing: 2 }
            RowLayout { spacing: 8
                Repeater { model: 5
                    Rectangle {
                        width: 46; height: 38; radius: 8; color: index + 1 === root.activeWorkspace ? theme.accent : theme.panel2
                        Text { anchors.centerIn: parent; text: index + 1; color: index + 1 === root.activeWorkspace ? theme.bg : theme.ink; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: root.activeWorkspace = index + 1 }
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            Text { text: "NOW PLAYING"; color: theme.muted; font.pixelSize: 11; font.letterSpacing: 2 }
            Text { text: "A NIGHT IN TUNISIA"; color: theme.ink; font.pixelSize: 18; font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Text { text: "Art Blakey & The Jazz Messengers\nBlue Note · 1958"; color: theme.muted; font.pixelSize: 12; lineHeight: 1.3 }
            RowLayout { spacing: 10
                Rectangle { width: 34; height: 34; radius: 17; color: theme.accent2; Text { anchors.centerIn: parent; text: "Ⅱ"; color: theme.bg; font.bold: true } }
                Rectangle { width: 190; height: 4; radius: 2; color: theme.line
                    Rectangle { width: 76; height: parent.height; radius: 2; color: theme.accent }
                }
            }
            Item { Layout.fillHeight: true }
            Text { text: "CAPTURE  ⌘⇧S\nLOCK     ⌘L"; color: theme.muted; font.pixelSize: 11; lineHeight: 1.4 }
        }
    }

    Rectangle {
        id: stage
        x: 366; y: 104; width: root.width - 396; height: root.height - 134
        radius: Tokens.geometry.radius; color: theme.panel; border.color: theme.line; border.width: 1
        Text { x: 28; y: 24; text: "NIGHT STUDY"; color: theme.muted; font.pixelSize: 11; font.letterSpacing: 3 }
        Text { x: 28; y: 54; text: theme.name; color: theme.ink; font.pixelSize: 31; font.bold: true }
        Text { x: 30; y: 101; text: "A functional composition for a quiet, expressive desktop."; color: theme.muted; font.pixelSize: 13 }

        Rectangle { x: 30; y: 152; width: parent.width - 60; height: 270; radius: 12; color: theme.panel2; border.color: theme.line; border.width: 1
            Text { x: 24; y: 22; text: "02"; color: theme.accent; font.pixelSize: 76; font.bold: true; opacity: 0.8 }
            Text { x: 28; y: 120; text: variant === "A" ? "LIGHT LEAKS\nAND EMPTY STREETS" : variant === "B" ? "RHYTHM\nIN THE MARGINS" : "PRINT NOISE\n/ LATE TRANSIT"; color: theme.ink; font.pixelSize: 34; font.bold: true; lineHeight: 0.9 }
            Rectangle { x: parent.width - 170; y: 34; width: 112; height: 180; rotation: variant === "B" ? -12 : 8; color: theme.accent; opacity: 0.75 }
            Rectangle { x: parent.width - 230; y: 86; width: 170; height: 18; rotation: -variant === "C" ? 0 : 6; color: theme.accent2; opacity: 0.82 }
        }
        RowLayout { x: 30; y: 450; width: parent.width - 60; spacing: 14
            Rectangle { Layout.fillWidth: true; height: 122; radius: 10; color: theme.panel2
                Column { anchors.fill: parent; anchors.margins: 16; spacing: 8
                    Text { text: "AUDIO"; color: theme.muted; font.pixelSize: 10; font.letterSpacing: 2 }
                    Text { text: "PipeWire"; color: theme.ink; font.pixelSize: 19 }
                    Text { text: "48 kHz  /  76%"; color: theme.accent; font.pixelSize: 12 }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 122; radius: 10; color: theme.panel2
                Column { anchors.fill: parent; anchors.margins: 16; spacing: 8
                    Text { text: "NETWORK"; color: theme.muted; font.pixelSize: 10; font.letterSpacing: 2 }
                    Text { text: "enp6s0"; color: theme.ink; font.pixelSize: 19 }
                    Text { text: "connected  /  1.2 MB/s"; color: theme.accent; font.pixelSize: 12 }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 122; radius: 10; color: theme.panel2
                Column { anchors.fill: parent; anchors.margins: 16; spacing: 8
                    Text { text: "SYSTEM"; color: theme.muted; font.pixelSize: 10; font.letterSpacing: 2 }
                    Text { text: "32°  ·  7%"; color: theme.ink; font.pixelSize: 19 }
                    Text { text: "quiet / ready"; color: theme.accent; font.pixelSize: 12 }
                }
            }
        }
        Rectangle { x: 30; y: 606; width: parent.width - 60; height: 1; color: theme.line }
        Text { x: 30; y: 628; text: "[ SPACE ]  open launcher"; color: theme.muted; font.pixelSize: 12 }
        Text { x: 30; y: 663; text: "Prototype surface · not active shell configuration"; color: theme.accent; font.pixelSize: 11 }

        Rectangle { visible: root.launcherOpen; x: 120; y: 170; width: 520; height: 210; radius: 14; color: theme.bg; border.color: theme.accent; border.width: 2
            Column { anchors.fill: parent; anchors.margins: 20; spacing: 14
                Text { text: "LAUNCH"; color: theme.accent2; font.pixelSize: 11; font.letterSpacing: 2 }
                TextInput { width: parent.width; color: theme.ink; font.pixelSize: 24; text: ""; focus: root.launcherOpen
                    Text { anchors.fill: parent; text: "Search applications…"; color: theme.muted; visible: !parent.text }
                }
                Text { text: "kitty     dolphin     pavucontrol     settings"; color: theme.muted; font.pixelSize: 12 }
            }
        }
        Rectangle { visible: root.controlOpen; x: parent.width - 270; y: 24; width: 238; height: 172; radius: 12; color: theme.bg; border.color: theme.line; border.width: 1
            Column { anchors.fill: parent; anchors.margins: 16; spacing: 10
                Text { text: "CONTROL CENTER"; color: theme.accent2; font.pixelSize: 11; font.letterSpacing: 1.5 }
                Text { text: "Brightness     82%"; color: theme.ink; font.pixelSize: 13 }
                Text { text: "Volume          76%"; color: theme.ink; font.pixelSize: 13 }
                Text { text: "Night mode      off"; color: theme.muted; font.pixelSize: 13 }
                Text { text: "VRR              fullscreen"; color: theme.accent; font.pixelSize: 13 }
            }
        }
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Space) { launcherOpen = !launcherOpen; event.accepted = true }
        if (event.key === Qt.Key_Escape) { launcherOpen = false; event.accepted = true }
        if (event.key === Qt.Key_A) { variant = "A"; event.accepted = true }
        if (event.key === Qt.Key_B) { variant = "B"; event.accepted = true }
        if (event.key === Qt.Key_C) { variant = "C"; event.accepted = true }
        if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) { activeWorkspace = event.key - Qt.Key_0; event.accepted = true }
    }
}
