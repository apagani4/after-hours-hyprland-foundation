import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

// LivingCanvas is the first spatial desktop study promoted into the shell.
// It is deliberately bottom-layer, non-exclusive and empty-workspace-only:
// the canvas offers direct actions without becoming a permanent dashboard or
// intercepting application input while work is in progress.
Item {
    id: canvas

    required property var shell
    required property var theme
    required property var monitor

    property var activeWorkspace: monitor ? monitor.activeWorkspace : null
    property bool hasWindows: activeWorkspace && activeWorkspace.toplevels
        ? activeWorkspace.toplevels.values.length > 0 : false
    property bool blockedBySurface: shell.launcherOpen || shell.controlOpen
        || shell.settingsOpen || shell.atlasOpen || shell.listeningOpen
        || shell.everydayOpen || shell.sessionOpen || shell.helpOpen
    property bool openField: shell.preferences.contextualDesk && activeWorkspace
        && !hasWindows && !activeWorkspace.hasFullscreen && !blockedBySurface
    property bool instrumentOpen: false
    property int clockPulse: shell.clockTick
    property string layout: shell.preferences.canvasLayout || "orbit"

    visible: openField
    opacity: openField ? 1 : 0

    Behavior on opacity {
        enabled: theme.motionEnabled
        NumberAnimation { duration: Math.max(100, theme.motionDuration * 1.15); easing.type: Easing.OutCubic }
    }

    function padded(value) {
        return String(value || 0).padStart(2, "0")
    }

    function comparable(value) {
        return String(value || "").toLowerCase()
            .replace(/\.desktop$/, "")
            .replace(/[^a-z0-9]/g, "")
    }

    function entryFor(id) {
        var value = String(id || "")
        if (value.length === 0) return null
        var entry = null
        try { entry = DesktopEntries.byId(value) } catch (error) {}
        if (!entry) {
            try { entry = DesktopEntries.heuristicLookup(value) } catch (error2) {}
        }
        if (entry) return entry
        var wanted = comparable(value)
        var entries = shell.applications || []
        for (var i = 0; i < entries.length; ++i) {
            var candidate = entries[i]
            var variants = [candidate.id, candidate.name, candidate.startupClass]
            for (var j = 0; j < variants.length; ++j) {
                var normalized = comparable(variants[j])
                if (normalized.length > 0 && (normalized === wanted
                        || normalized.endsWith(wanted) || wanted.endsWith(normalized)))
                    return candidate
            }
        }
        return null
    }

    property var favoriteEntries: {
        var ignored = shell.preferences.state
        var ids = shell.preferences.dockFavorites || []
        var result = []
        for (var i = 0; i < ids.length && result.length < 6; ++i) {
            var entry = entryFor(ids[i])
            if (entry && !entry.noDisplay) result.push(entry)
        }
        return result
    }

    function iconSource(entry) {
        var icon = entry ? String(entry.icon || "") : ""
        return icon.length > 0 && Quickshell.hasThemeIcon(icon)
            ? Quickshell.iconPath(icon) : ""
    }

    function launch(entry) {
        if (entry && entry.execute) entry.execute()
    }

    function clockText() {
        var ignored = clockPulse
        return Qt.formatTime(new Date(), "HH:mm")
    }

    function dateText() {
        var ignored = clockPulse
        return Qt.formatDate(new Date(), "dddd, d MMMM")
    }

    function workspaceText() {
        return activeWorkspace ? padded(activeWorkspace.id) : "—"
    }

    // A restrained field mark: it gives the empty workspace a center of
    // gravity without turning the background into a second application.
    Item {
        id: orbitStudy
        visible: canvas.layout !== "editorial"
        anchors.fill: parent

        property real centerX: width * 0.54
        property real centerY: Math.min(height - 270, Math.max(300, height * 0.48))
        property real orbitRadius: Math.min(230, Math.max(160, width * 0.13))

        Rectangle {
            x: orbitStudy.centerX - orbitStudy.orbitRadius
            y: orbitStudy.centerY - orbitStudy.orbitRadius
            width: orbitStudy.orbitRadius * 2
            height: width
            radius: width / 2
            color: "transparent"
            border.color: theme.line
            border.width: 1
            opacity: 0.72
        }

        Rectangle {
            x: orbitStudy.centerX - 92
            y: orbitStudy.centerY - 92
            width: 184
            height: 184
            radius: width / 2
            color: theme.inkDeep
            opacity: 0.68
            border.color: theme.hairline
            border.width: 1
        }

        Rectangle {
            x: orbitStudy.centerX - 62
            y: orbitStudy.centerY - 62
            width: 124
            height: 124
            radius: width / 2
            color: theme.panel
            border.color: theme.accent
            border.width: 1

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 29
                text: "FIELD"
                color: theme.accent
                font.family: theme.numericFont
                font.pixelSize: 10
                font.letterSpacing: 1.7
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 48
                text: canvas.workspaceText()
                color: theme.paper
                font.family: theme.displayFont
                font.pixelSize: 42
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 96
                text: "EMPTY / READY"
                color: theme.muted
                font.family: theme.numericFont
                font.pixelSize: 8
                font.letterSpacing: 1.0
            }

            MouseArea {
                id: centerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: shell.toggleLauncher()
            }
            ToolTip.visible: centerMouse.containsMouse
            ToolTip.text: "Find an application  ·  Super+Space"
        }

        Repeater {
            model: canvas.favoriteEntries
            delegate: Item {
                required property var modelData
                required property int index
                property real angle: (index - (canvas.favoriteEntries.length - 1) / 2) * 0.72 - Math.PI / 2
                property bool hovered: favoriteMouse.containsMouse
                x: orbitStudy.centerX + Math.cos(angle) * orbitStudy.orbitRadius - width / 2
                y: orbitStudy.centerY + Math.sin(angle) * orbitStudy.orbitRadius - height / 2
                width: 112
                height: 86

                Rectangle {
                    anchors.centerIn: parent
                    width: 52
                    height: 52
                    radius: width / 2
                    color: parent.hovered ? theme.panelRaised : theme.inkDeep
                    opacity: parent.hovered ? 0.98 : 0.82
                    border.color: parent.hovered ? theme.accent : theme.line
                    border.width: 1
                }
                IconImage {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 18
                    width: 24
                    height: 24
                    source: canvas.iconSource(modelData)
                    visible: source.length > 0
                    z: 1
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 19
                    text: String(modelData.name || modelData.id || "App").slice(0, 1).toUpperCase()
                    color: theme.paper
                    font.family: theme.displayFont
                    font.pixelSize: 20
                    font.bold: true
                    // Keep the typographic mark underneath a theme icon. If
                    // an icon path exists but does not render on another
                    // installation, the application remains identifiable.
                    z: 0
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 65
                    width: 112
                    text: String(modelData.name || modelData.id || "Application")
                    color: parent.hovered ? theme.paper : theme.muted
                    font.family: theme.bodyFont
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }
                MouseArea {
                    id: favoriteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: canvas.launch(modelData)
                }
                ToolTip.visible: favoriteMouse.containsMouse
                ToolTip.text: "Open " + String(modelData.name || modelData.id || "application")
            }
        }
    }

    // The alternate study is intentionally a different hierarchy, not just
    // the same orbit with a new color. It reads as a quiet editorial index.
    Item {
        id: editorialStudy
        visible: canvas.layout === "editorial"
        anchors.fill: parent

        Rectangle {
            x: parent.width * 0.48
            y: 128
            width: 1
            height: Math.max(220, parent.height - 360)
            color: theme.line
        }
        Rectangle {
            x: parent.width * 0.48
            y: 128
            width: Math.min(280, parent.width * 0.18)
            height: 2
            color: theme.accent
        }

        Text {
            x: parent.width * 0.55
            y: 106
            text: "THE OPEN FIELD"
            color: theme.accent
            font.family: theme.numericFont
            font.pixelSize: 10
            font.letterSpacing: 1.8
        }
        Text {
            x: parent.width * 0.55
            y: 132
            text: canvas.clockText()
            color: theme.paper
            font.family: theme.displayFont
            font.pixelSize: Math.min(88, Math.max(54, parent.width * 0.048))
            font.bold: true
        }
        Text {
            x: parent.width * 0.55
            y: 224
            text: canvas.dateText()
            color: theme.muted
            font.family: theme.bodyFont
            font.pixelSize: 13
        }
        Text {
            x: parent.width * 0.55
            y: 260
            text: "WORKSPACE " + canvas.workspaceText() + "  /  EMPTY"
            color: theme.accentAlt
            font.family: theme.numericFont
            font.pixelSize: 10
            font.letterSpacing: 1.1
        }

        Column {
            x: parent.width * 0.55
            y: 330
            spacing: 9
            Repeater {
                model: canvas.favoriteEntries
                delegate: Item {
                    required property var modelData
                    width: Math.min(370, editorialStudy.width * 0.30)
                    height: 34
                    property bool hovered: editorialMouse.containsMouse
                    Rectangle { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; radius: 14; color: parent.hovered ? theme.accent : theme.inkDeep; border.color: theme.line; border.width: 1 }
                    IconImage { anchors.centerIn: parent; width: 16; height: 16; source: canvas.iconSource(modelData); visible: source.length > 0; z: 1 }
                    Text { anchors.centerIn: parent; text: String(modelData.name || modelData.id || "App").slice(0, 1).toUpperCase(); color: theme.paper; font.family: theme.displayFont; font.pixelSize: 12; font.bold: true; z: 0 }
                    Text { anchors.left: parent.left; anchors.leftMargin: 42; anchors.verticalCenter: parent.verticalCenter; text: String(modelData.name || modelData.id || "Application"); color: parent.hovered ? theme.paper : theme.muted; font.family: theme.bodyFont; font.pixelSize: 13; elide: Text.ElideRight; width: parent.width - 48 }
                    MouseArea { id: editorialMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: canvas.launch(modelData) }
                    ToolTip.visible: editorialMouse.containsMouse
                    ToolTip.text: "Open " + String(modelData.name || modelData.id || "application")
                }
            }
        }
    }

    Column {
        id: fieldHeading
        anchors.left: parent.left
        anchors.leftMargin: 68
        y: Math.max(132, parent.height * 0.23)
        spacing: 6

        Text {
            text: "AFTER HOURS  /  LIVING CANVAS"
            color: theme.accent
            font.family: theme.numericFont
            font.pixelSize: 10
            font.letterSpacing: 1.4
        }
        Text {
            text: canvas.layout === "editorial" ? "A PLACE TO BEGIN" : "OPEN FIELD"
            color: theme.paper
            font.family: theme.displayFont
            font.pixelSize: 30
            font.bold: true
        }
        Text {
            text: canvas.layout === "editorial" ? "Choose a thread or open the field guide." : "Choose a thread or search the desk."
            color: theme.muted
            font.family: theme.bodyFont
            font.pixelSize: 12
        }
    }

    Row {
        id: quickActions
        anchors.left: parent.left
        anchors.leftMargin: 68
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 142
        spacing: 18

        Repeater {
            model: [
                { label: "SEARCH", key: "SUPER + SPACE", action: "search" },
                { label: "TERMINAL", key: "SUPER + Q", action: "terminal" },
                { label: "FILES", key: "SUPER + E", action: "files" },
                { label: "GUIDE", key: "SUPER + F1", action: "guide" }
            ]
            delegate: Item {
                required property var modelData
                width: modelData.label === "TERMINAL" ? 102 : 86
                height: 48
                property bool hovered: quickMouse.containsMouse
                Text { anchors.left: parent.left; anchors.top: parent.top; text: modelData.label; color: parent.hovered ? theme.paper : theme.muted; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
                Text { anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 22; text: modelData.key; color: theme.line; font.family: theme.numericFont; font.pixelSize: 8 }
                Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: parent.hovered ? 2 : 1; color: parent.hovered ? theme.accent : theme.line }
                MouseArea {
                    id: quickMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.action === "search") shell.toggleLauncher()
                        else if (modelData.action === "terminal") shell.openTerminal()
                        else if (modelData.action === "files") shell.openFileManager()
                        else shell.toggleHelp()
                    }
                }
                ToolTip.visible: quickMouse.containsMouse
                ToolTip.text: modelData.label + "  ·  " + modelData.key
            }
        }
    }

    Item {
        id: signalInstrument
        visible: !!shell.activePlayer
        anchors.right: parent.right
        anchors.rightMargin: 72
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 142
        width: Math.min(360, parent.width * 0.25)
        height: instrumentOpen ? 108 : 64

        Rectangle { anchors.left: parent.left; anchors.top: parent.top; width: 2; height: parent.height; color: theme.accentAlt }
        Text { x: 16; y: 0; text: "CURRENT SIGNAL"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9; font.letterSpacing: 1.2 }
        Text { x: 16; y: 19; width: parent.width - 26; text: shell.activePlayer ? (shell.activePlayer.trackTitle || "Untitled track") : ""; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 16; font.bold: true; elide: Text.ElideRight }
        Text { x: 16; y: 42; width: parent.width - 26; text: shell.activePlayer ? (shell.activePlayer.trackArtist || shell.activePlayer.identity || "MPRIS") : ""; color: theme.accentAlt; font.family: theme.bodyFont; font.pixelSize: 11; elide: Text.ElideRight }

        Row {
            x: 16
            y: 72
            spacing: 12
            visible: instrumentOpen
            Text { text: "PREV"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9; visible: shell.activePlayer && shell.activePlayer.canGoPrevious; MouseArea { anchors.fill: parent; onClicked: shell.previousMedia(shell.activePlayer) } }
            Text { text: shell.activePlayer && shell.activePlayer.isPlaying ? "PAUSE" : "PLAY"; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 9; MouseArea { anchors.fill: parent; onClicked: shell.toggleMedia(shell.activePlayer) } }
            Text { text: "NEXT"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9; visible: shell.activePlayer && shell.activePlayer.canGoNext; MouseArea { anchors.fill: parent; onClicked: shell.nextMedia(shell.activePlayer) } }
        }

        MouseArea {
            id: instrumentMouse
            anchors.fill: parent
            z: -1
            hoverEnabled: true
            onClicked: signalInstrument.instrumentOpen = !signalInstrument.instrumentOpen
        }
        ToolTip.visible: instrumentMouse.containsMouse
        ToolTip.text: "Open inline media controls"
    }
}
