import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "./ui" as Ui

// The active visual direction is intentionally built as three instruments:
// orientation, context and utility. The layer remains a real per-monitor bar,
// but its painted surfaces do not form one generic full-width dashboard.
Item {
    id: bar

    required property var shell
    required property var theme
    required property var monitor

    property int refreshToken: 0
    property bool focused: shell.activeMonitorName
        && monitor && monitor.name === shell.activeMonitorName
    property real utilityWidth: focused ? (bar.width < 1300 ? 372 : 510) : 246
    property real orientationWidth: focused ? 390 : 300

    property var workspaceIds: {
        var ignored = refreshToken
        var values = Hyprland.workspaces.values
        var ids = []
        for (var i = 0; i < values.length; ++i) {
            var id = Number(values[i].id)
            if (isFinite(id) && id > 0 && ids.indexOf(id) < 0) ids.push(id)
        }
        ids.sort(function(a, b) { return a - b })
        return ids.length > 0 ? ids : [1]
    }

    property var workspaceDisplayIds: {
        var ids = workspaceIds.slice()
        if (ids.length <= 9) return ids
        var activeId = monitor && monitor.activeWorkspace ? Number(monitor.activeWorkspace.id) : ids[0]
        var activeIndex = ids.indexOf(activeId)
        if (activeIndex < 0) activeIndex = 0
        var start = Math.max(0, Math.min(ids.length - 9, activeIndex - 4))
        return ids.slice(start, start + 9)
    }

    property var visibleActionItems: bar.width < 1300 ? actionItems.slice(0, 5) : actionItems

    property var actionItems: [
        { name: "Search", shortcut: "Super + Space", kind: "search", icon: "system-search", glyph: "⌕" },
        { name: "Audio", shortcut: "MIX", kind: "mix", icon: "audio-volume-high", glyph: "◖" },
        { name: "Listen", shortcut: "MPRIS", kind: "listening", icon: "media-playback-start", glyph: "▶" },
        { name: "Atlas", shortcut: "Windows", kind: "atlas", icon: "view-grid", glyph: "▦" },
        { name: "Studio", shortcut: "Super + ,", kind: "studio", icon: "preferences-system", glyph: "⚙" },
        { name: "Guide", shortcut: "Super + F1", kind: "guide", icon: "help-contents", glyph: "?" },
        { name: "Session", shortcut: "Lock / power", kind: "session", icon: "system-log-out", glyph: "⎋" }
    ]

    function workspaceWindows(id) {
        var values = Hyprland.workspaces.values
        for (var i = 0; i < values.length; ++i)
            if (Number(values[i].id) === Number(id)) return values[i].windows || 0
        return 0
    }

    function activeWindow() {
        var ignored = refreshToken
        var workspace = monitor ? monitor.activeWorkspace : null
        var values = workspace && workspace.toplevels ? workspace.toplevels.values : []
        for (var i = 0; i < values.length; ++i)
            if (values[i] && values[i].activated) return values[i]
        return null
    }

    function activeAppId(window) {
        var raw = window && window.lastIpcObject ? window.lastIpcObject : {}
        var wayland = window && window.wayland ? window.wayland : null
        return String(wayland && wayland.appId || raw.class || "Application")
    }

    function activeAppLabel(window) {
        var id = activeAppId(window)
        var entry = null
        try { entry = DesktopEntries.heuristicLookup(id) } catch (error) {}
        if (entry && entry.name) return String(entry.name)
        var entries = shell.applications || []
        var wanted = id.toLowerCase().replace(/[^a-z0-9]/g, "")
        for (var i = 0; i < entries.length; ++i) {
            var candidate = entries[i]
            var variants = [candidate.id, candidate.startupClass, candidate.name]
            for (var j = 0; j < variants.length; ++j) {
                var normalized = String(variants[j] || "").toLowerCase().replace(/[^a-z0-9]/g, "")
                if (normalized.length > 0 && (normalized === wanted
                        || normalized.endsWith(wanted) || wanted.endsWith(normalized)))
                    return String(candidate.name || id)
            }
        }
        return id
    }

    function actionActive(kind) {
        if (kind === "search") return shell.launcherOpen
        if (kind === "mix") return shell.controlOpen
        if (kind === "listening") return shell.listeningOpen
        if (kind === "atlas") return shell.atlasOpen
        if (kind === "studio") return shell.settingsOpen
        if (kind === "guide") return shell.helpOpen
        if (kind === "session") return shell.sessionOpen
        return false
    }

    function activateAction(kind) {
        if (kind === "search") shell.toggleLauncher()
        else if (kind === "mix") shell.toggleControl()
        else if (kind === "listening") shell.toggleListeningRoom()
        else if (kind === "atlas") shell.toggleAtlas()
        else if (kind === "studio") shell.toggleStudio()
        else if (kind === "guide") shell.toggleHelp()
        else if (kind === "session") shell.toggleSession()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            var names = ["openwindow", "closewindow", "movewindow", "movewindowv2",
                         "workspace", "workspacev2", "activewindow", "activewindowv2",
                         "focusedmon", "urgent", "fullscreen"]
            if (names.indexOf(event.name) >= 0) bar.refreshToken += 1
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: bar.theme.line
        opacity: 0.7
    }

    // Orientation: the active workspace is the large number; the remaining
    // workspaces are a readable index, not a row of anonymous dots.
    Rectangle {
        id: orientation
        x: 18
        y: 7
        width: bar.orientationWidth
        height: Math.max(48, parent.height - 14)
        color: Qt.rgba(theme.inkDeep.r, theme.inkDeep.g, theme.inkDeep.b, 0.94)
        border.color: theme.line
        border.width: 1

        Rectangle { x: 0; y: 0; width: 4; height: parent.height; color: theme.accent }
        Text {
            x: 18
            y: 8
            text: "FIELD / " + (bar.monitor && bar.monitor.name ? bar.monitor.name : "DISPLAY")
            color: theme.accentAlt
            font.family: theme.numericFont
            font.pixelSize: 9
            font.letterSpacing: 1.4
        }
        Text {
            x: 18
            y: 22
            text: bar.monitor && bar.monitor.activeWorkspace
                ? String(bar.monitor.activeWorkspace.id).padStart(2, "0") : "—"
            color: theme.ink
            font.family: theme.numericFont
            font.pixelSize: 25
            font.bold: true
        }
        Text {
            x: 57
            y: 35
            text: "ACTIVE"
            color: theme.muted
            font.family: theme.numericFont
            font.pixelSize: 9
            font.letterSpacing: 1.3
        }
        Row {
            x: 112
            y: 12
            spacing: 4
            Repeater {
                model: bar.workspaceDisplayIds
                delegate: Item {
                    required property int modelData
                    width: 24
                    height: 34
                    property bool active: bar.monitor && bar.monitor.activeWorkspace
                        && Number(bar.monitor.activeWorkspace.id) === Number(modelData)
                    property int windows: bar.workspaceWindows(modelData)
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 0
                        text: String(modelData).padStart(2, "0")
                        color: parent.active ? theme.ink : theme.muted
                        opacity: parent.active ? 1 : parent.windows > 0 ? 0.86 : 0.55
                        font.family: theme.numericFont
                        font.pixelSize: parent.active ? 14 : 12
                        font.bold: parent.active
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: parent.active ? 20 : parent.windows > 0 ? 8 : 3
                        height: parent.active ? 3 : 1
                        color: parent.active ? theme.accent : parent.windows > 0 ? theme.accentAlt : theme.line
                    }
                    MouseArea {
                        id: workspaceMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.shell.dispatchWorkspace(modelData)
                    }
                    ToolTip.visible: workspaceMouse.containsMouse
                    ToolTip.text: "Workspace " + modelData + "  ·  " + windows + " windows"
                }
            }
        }
    }

    // Context: a compact, living title plate. It gives the desktop a visual
    // centre without repeating the product name on every monitor.
    Rectangle {
        id: context
        x: orientation.x + orientation.width + 16
        y: 7
        width: Math.max(180, utility.x - x - 16)
        height: Math.max(48, parent.height - 14)
        color: focusMouse.containsMouse ? theme.panelRaised : theme.panel
        border.color: focusMouse.containsMouse ? theme.hairline : theme.line
        border.width: 1

        Rectangle { x: 0; y: 0; width: 72; height: 3; color: theme.gold }
        Ui.AHIcon {
            x: 16
            y: 15
            width: 25
            height: 25
            theme: bar.theme
            application: !!bar.activeWindow()
            label: bar.activeWindow() ? bar.activeAppLabel(bar.activeWindow()) : ""
            iconName: bar.activeWindow() ? bar.activeAppId(bar.activeWindow()) : "go-home"
            fallbackIcon: "application-x-executable"
            fallbackGlyph: bar.activeWindow() ? "·" : "∿"
        }
        Column {
            x: 55
            y: 10
            width: Math.max(100, parent.width - 72)
            spacing: 1
            Text {
                width: parent.width
                text: bar.activeWindow()
                    ? String(bar.activeWindow().title || bar.activeAppLabel(bar.activeWindow()))
                    : bar.shell.activePlayer
                        ? String(bar.shell.activePlayer.trackTitle || "Playing") : "Open field"
                color: theme.ink
                font.family: theme.displayFont
                font.pixelSize: 14
                font.bold: true
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: bar.activeWindow()
                    ? bar.activeAppLabel(bar.activeWindow())
                    : bar.shell.activePlayer
                        ? String(bar.shell.activePlayer.trackArtist || bar.shell.activePlayer.identity || "MPRIS")
                        : (bar.focused ? "Workspace " + (bar.monitor && bar.monitor.activeWorkspace ? bar.monitor.activeWorkspace.id : "—") : "Secondary display")
                color: theme.muted
                font.family: theme.numericFont
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 13
            y: 18
            text: bar.activeWindow() ? "FOCUS" : bar.shell.activePlayer ? "MEDIA" : "FIELD"
            color: bar.activeWindow() ? theme.accent : theme.muted
            font.family: theme.numericFont
            font.pixelSize: 9
            font.letterSpacing: 1.3
        }
        MouseArea {
            id: focusMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (bar.activeWindow()) bar.shell.activateWindow(bar.activeWindow())
        }
        ToolTip.visible: focusMouse.containsMouse
        ToolTip.text: bar.activeWindow() ? "Focused window  ·  click to return" : "Desktop field"
    }

    // Utility: actions become icon-led controls with labels large enough to
    // read, while status information keeps a quieter hierarchy.
    Rectangle {
        id: utility
        x: parent.width - bar.utilityWidth - 18
        y: 7
        width: bar.utilityWidth
        height: Math.max(48, parent.height - 14)
        color: theme.panel
        border.color: theme.line
        border.width: 1

        Row {
            visible: bar.focused
            x: 10
            y: 4
            spacing: 1
            Repeater {
                model: bar.visibleActionItems
                delegate: Item {
                    required property var modelData
                    width: 47
                    height: utility.height - 8
                    property bool active: bar.actionActive(modelData.kind)
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        color: parent.active ? theme.panelRaised : actionMouse.containsMouse ? theme.darkPlum : "transparent"
                        border.color: parent.active ? theme.accent : actionMouse.containsMouse ? theme.line : "transparent"
                        border.width: parent.active || actionMouse.containsMouse ? 1 : 0
                    }
                    Ui.AHIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 4
                        width: 19
                        height: 19
                        theme: bar.theme
                        iconName: String(modelData.icon || "")
                        fallbackGlyph: modelData.glyph
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 27
                        text: modelData.name
                        color: parent.active ? theme.ink : theme.muted
                        font.family: theme.bodyFont
                        font.pixelSize: 9
                        font.bold: parent.active
                    }
                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.activateAction(modelData.kind)
                    }
                    ToolTip.visible: actionMouse.containsMouse
                    ToolTip.text: modelData.name + "  ·  " + modelData.shortcut
                }
            }
        }

        Row {
            visible: !bar.focused
            anchors.left: parent.left
            anchors.leftMargin: 14
            y: 11
            spacing: 12
            Text { text: bar.shell.audioLabel; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11 }
            Text { text: bar.shell.networkConnected ? "Online" : "Offline"; color: bar.shell.networkConnected ? theme.muted : theme.accent; font.family: theme.bodyFont; font.pixelSize: 11 }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 8
            spacing: -1
            Text {
                anchors.right: parent.right
                text: bar.shell.clockTick >= 0 ? Qt.formatTime(new Date(), "HH:mm") : ""
                color: theme.ink
                font.family: theme.numericFont
                font.pixelSize: 19
                font.bold: true
            }
            Text {
                anchors.right: parent.right
                text: Qt.formatDate(new Date(), "ddd d MMM")
                color: theme.muted
                font.family: theme.bodyFont
                font.pixelSize: 10
            }
        }

        Row {
            visible: bar.focused && SystemTray.items.values.length > 0
            anchors.right: parent.right
            anchors.rightMargin: 104
            y: 14
            spacing: 4
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    required property var modelData
                    width: 20
                    height: 24
                    Ui.AHIcon { anchors.centerIn: parent; width: 17; height: 17; theme: bar.theme; iconName: modelData.icon || ""; fallbackGlyph: "•" }
                    MouseArea { id: trayMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.activate() }
                    ToolTip.visible: trayMouse.containsMouse
                    ToolTip.text: modelData.tooltipTitle || modelData.title || modelData.id
                }
            }
        }

        Item {
            visible: bar.focused
            anchors.right: parent.right
            anchors.rightMargin: 72
            y: 13
            width: 23
            height: 24
            Ui.AHIcon { anchors.centerIn: parent; width: 18; height: 18; theme: bar.theme; iconName: "notifications"; fallbackGlyph: "•" }
            Text { anchors.right: parent.right; anchors.top: parent.top; visible: bar.shell.notificationCount > 0; text: String(Math.min(9, bar.shell.notificationCount)); color: theme.gold; font.family: theme.numericFont; font.pixelSize: 9; font.bold: true }
            MouseArea { id: attentionMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.shell.openNotifications() }
            ToolTip.visible: attentionMouse.containsMouse
            ToolTip.text: bar.shell.notificationCount > 0 ? "Notifications" : "No notifications"
        }
    }
}
