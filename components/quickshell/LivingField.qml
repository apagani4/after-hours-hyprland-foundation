import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland

Item {
    id: field

    required property var shell
    required property var theme
    required property var monitor

    property var activeWorkspace: monitor ? monitor.activeWorkspace : null
    property bool hasWindows: activeWorkspace && activeWorkspace.toplevels
        ? activeWorkspace.toplevels.values.length > 0 : false
    property bool blockedBySurface: shell.launcherOpen || shell.controlOpen
        || shell.settingsOpen || shell.atlasOpen || shell.listeningOpen || shell.everydayOpen
    property bool openField: shell.preferences.contextualDesk && activeWorkspace
        && !hasWindows && !activeWorkspace.hasFullscreen && !blockedBySurface
    property int clockPulse: shell.clockTick

    visible: openField
    opacity: openField ? 1 : 0

    Behavior on opacity {
        enabled: theme.motionEnabled
        NumberAnimation { duration: theme.motionDuration * 1.15; easing.type: Easing.OutCubic }
    }

    function padded(value) {
        return String(value || 0).padStart(2, "0")
    }

    // This is a background-layer composition, not another interactive panel.
    // It gives an empty workspace a quiet point of entry and leaves input to
    // the compositor and applications above it.
    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            x: 64 + index * (parent.width - 128) / 3
            y: 112
            width: 1
            height: Math.max(160, parent.height - 210)
            color: field.theme.line
            opacity: 0.18
        }
    }

    Rectangle {
        x: 64
        y: 112
        width: Math.min(420, parent.width * 0.30)
        height: 1
        color: field.theme.accent
        opacity: 0.8
    }

    RowLayout {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 64
        anchors.rightMargin: 64
        anchors.bottomMargin: 72
        spacing: 34

        ColumnLayout {
            Layout.preferredWidth: Math.min(520, field.width * 0.42)
            spacing: 3

            Text {
                text: "OPEN FIELD  /  WORKSPACE " + field.padded(field.activeWorkspace ? field.activeWorkspace.id : 0)
                color: field.theme.accent
                font.family: field.theme.numericFont
                font.pixelSize: 11
                font.letterSpacing: 1.4
            }
            Text {
                text: "WORKSPACE " + field.padded(field.activeWorkspace ? field.activeWorkspace.id : 0)
                color: field.theme.ink
                font.family: field.theme.displayFont
                font.pixelSize: Math.min(42, Math.max(28, field.width * 0.025))
                font.bold: true
            }
            Text {
                text: field.hasWindows ? "WORKING" : "EMPTY / READY"
                color: field.theme.muted
                font.family: field.theme.numericFont
                font.pixelSize: 11
                font.letterSpacing: 1.1
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 68
            color: field.theme.line
        }

        ColumnLayout {
            Layout.preferredWidth: Math.min(430, field.width * 0.30)
            spacing: 4
            visible: shell.preferences.contextualMedia && !!shell.activePlayer

            Text {
                text: shell.activePlayer && shell.activePlayer.isPlaying ? "CURRENT SIGNAL / PLAYING" : "CURRENT SIGNAL / PAUSED"
                color: field.theme.muted
                font.family: field.theme.numericFont
                font.pixelSize: 10
                font.letterSpacing: 1.1
            }
            Text {
                text: shell.activePlayer ? (shell.activePlayer.trackTitle || "Untitled track") : ""
                color: field.theme.ink
                font.family: field.theme.displayFont
                font.pixelSize: 17
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: shell.activePlayer ? (shell.activePlayer.trackArtist || shell.activePlayer.identity || "MPRIS") : ""
                color: field.theme.accentAlt
                font.family: field.theme.bodyFont
                font.pixelSize: 12
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: shell.activePlayer ? (shell.activePlayer.trackAlbum || "SINGLE") : ""
                color: field.theme.muted
                font.family: field.theme.numericFont
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 64
        anchors.bottomMargin: 78
        spacing: 14
        Text {
            text: field.hasWindows ? "FIELD / ACTIVE" : "FIELD / OPEN"
            color: field.theme.line
            font.family: field.theme.numericFont
            font.pixelSize: 10
            font.letterSpacing: 1.1
        }
    }

    // These are direct entry points, not another overlay. They are present
    // only while the workspace is genuinely empty, so the field teaches the
    // first actions without claiming the whole desktop as an input surface.
    Row {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 64
        anchors.bottomMargin: 184
        spacing: 8

        Item {
            width: 104; height: 30
            Text { anchors.centerIn: parent; text: "SEARCH"; color: field.theme.paper; font.family: field.theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: field.theme.accent }
            MouseArea { id: searchEntry; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: field.shell.toggleLauncher() }
            ToolTip.visible: searchEntry.containsMouse
            ToolTip.text: "Search applications  ·  Super+Space"
        }
        Item {
            width: 104; height: 30
            Text { anchors.centerIn: parent; text: "TERMINAL"; color: field.theme.paper; font.family: field.theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: field.theme.accentAlt }
            MouseArea { id: terminalEntry; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: field.shell.openTerminal() }
            ToolTip.visible: terminalEntry.containsMouse
            ToolTip.text: "Open terminal  ·  Super+Q"
        }
        Item {
            width: 88; height: 30
            Text { anchors.centerIn: parent; text: "FILES"; color: field.theme.paper; font.family: field.theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: field.theme.accentAlt }
            MouseArea { id: filesEntry; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: field.shell.openFileManager() }
            ToolTip.visible: filesEntry.containsMouse
            ToolTip.text: "Open files  ·  Super+E"
        }
        Item {
            width: 88; height: 30
            Text { anchors.centerIn: parent; text: "GUIDE"; color: field.theme.paper; font.family: field.theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: field.theme.glow }
            MouseArea { id: guideEntry; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: field.shell.toggleHelp() }
            ToolTip.visible: guideEntry.containsMouse
            ToolTip.text: "Field guide  ·  Super+F1"
        }
    }
}
