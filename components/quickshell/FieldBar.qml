import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "./ui" as Ui

// FieldBar is the persistent orientation layer. It keeps only information
// that helps the user return to work: real workspaces, the focused context,
// time, and explicit actions. The larger tools remain on demand.
Item {
    id: bar

    required property var shell
    required property var theme
    required property var monitor

    property int refreshToken: 0
    property bool focused: shell.activeMonitorName
        && monitor && monitor.name === shell.activeMonitorName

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
        anchors.fill: parent
        color: bar.theme.panel
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: bar.theme.hairline
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 22
        anchors.topMargin: Math.max(6, bar.theme.barInsetTop)
        anchors.bottomMargin: Math.max(6, bar.theme.barInsetTop)
        spacing: 16

        Row {
            visible: bar.shell.preferences.showWorkspaces
            Layout.preferredWidth: Math.min(380, Math.max(116, bar.workspaceIds.length * 38 + 22))
            Layout.minimumWidth: 116
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            Repeater {
                model: bar.workspaceIds
                delegate: Item {
                    required property int modelData
                    width: 34
                    height: 46
                    property bool active: bar.monitor && bar.monitor.activeWorkspace
                        && Number(bar.monitor.activeWorkspace.id) === Number(modelData)
                    property int windows: bar.workspaceWindows(modelData)
                    opacity: active ? 1 : windows > 0 ? 0.88 : 0.62

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 3
                        text: String(modelData).padStart(2, "0")
                        color: parent.active ? bar.theme.paper : bar.theme.muted
                        font.family: bar.theme.numericFont
                        font.pixelSize: parent.active ? 16 : 14
                        font.bold: parent.active
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: parent.active ? 26 : parent.windows > 0 ? 10 : 3
                        height: parent.active ? 3 : 1
                        color: parent.active ? bar.theme.accent : parent.windows > 0 ? bar.theme.accentAlt : bar.theme.line
                    }
                    MouseArea {
                        id: workspaceMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.shell.dispatchWorkspace(modelData)
                    }
                    ToolTip.visible: workspaceMouse.containsMouse
                    ToolTip.text: "Workspace " + modelData + "  ·  " + windows + " window" + (windows === 1 ? "" : "s")
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 34
            color: bar.theme.line
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 170
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: bar.focused && bar.activeWindow()
                    ? (bar.activeWindow().title || bar.activeAppId(bar.activeWindow()) || "Focused window")
                    : bar.shell.activePlayer
                        ? (bar.shell.activePlayer.trackTitle || "Playing")
                        : "Ready"
                color: bar.theme.paper
                font.family: bar.theme.displayFont
                font.pixelSize: 14
                font.bold: true
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: bar.focused && bar.activeWindow()
                    ? bar.activeAppLabel(bar.activeWindow())
                    : bar.shell.activePlayer
                        ? (bar.shell.activePlayer.trackArtist || bar.shell.activePlayer.identity || "MPRIS")
                        : (bar.focused ? "Workspace " + (bar.monitor && bar.monitor.activeWorkspace ? bar.monitor.activeWorkspace.id : "—") : "Secondary display")
                color: bar.theme.muted
                font.family: bar.theme.bodyFont
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Row {
            visible: bar.focused
            Layout.preferredWidth: 478
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            Repeater {
                model: bar.actionItems
                delegate: Item {
                    required property var modelData
                    width: 64
                    height: 46
                    property bool active: bar.actionActive(modelData.kind)

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        color: parent.active ? bar.theme.panelRaised : actionMouse.containsMouse ? bar.theme.darkPlum : "transparent"
                        border.color: parent.active ? bar.theme.accent : actionMouse.containsMouse ? bar.theme.line : "transparent"
                        border.width: parent.active || actionMouse.containsMouse ? 1 : 0
                    }
                    Ui.AHIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 3
                        width: 20
                        height: 20
                        theme: bar.theme
                        iconName: String(modelData.icon || "")
                        fallbackGlyph: modelData.glyph
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 27
                        text: modelData.name
                        color: parent.active ? bar.theme.paper : bar.theme.muted
                        font.family: bar.theme.bodyFont
                        font.pixelSize: 10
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

        Column {
            visible: bar.shell.preferences.showClock
            Layout.preferredWidth: 116
            Layout.alignment: Qt.AlignVCenter
            spacing: 0
            Text {
                anchors.right: parent.right
                text: bar.shell.clockTick >= 0 ? Qt.formatTime(new Date(), "HH:mm") : ""
                color: bar.theme.paper
                font.family: bar.theme.numericFont
                font.pixelSize: 20
                font.bold: true
            }
            Text {
                anchors.right: parent.right
                text: Qt.formatDate(new Date(), "ddd d MMM")
                color: bar.theme.muted
                font.family: bar.theme.bodyFont
                font.pixelSize: 11
            }
        }

        Row {
            visible: bar.focused && SystemTray.items.values.length > 0
            Layout.preferredWidth: Math.min(132, SystemTray.items.values.length * 28)
            Layout.alignment: Qt.AlignVCenter
            spacing: 5
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    required property var modelData
                    width: 24
                    height: 32
                    Ui.AHIcon {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        theme: bar.theme
                        iconName: modelData.icon || ""
                        fallbackGlyph: "•"
                    }
                    MouseArea {
                        id: trayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.activate()
                    }
                    ToolTip.visible: trayMouse.containsMouse
                    ToolTip.text: modelData.tooltipTitle || modelData.title || modelData.id
                }
            }
        }

        Row {
            Layout.preferredWidth: bar.focused ? 184 : 136
            Layout.alignment: Qt.AlignVCenter
            spacing: 10
            Text {
                text: bar.shell.audioLabel
                color: bar.theme.muted
                font.family: bar.theme.bodyFont
                font.pixelSize: 11
            }
            Text {
                visible: bar.shell.preferences.showNetwork
                text: bar.shell.networkConnected ? "Online" : "Offline"
                color: bar.shell.networkConnected ? bar.theme.muted : bar.theme.accent
                font.family: bar.theme.bodyFont
                font.pixelSize: 11
            }
            Item {
                visible: bar.focused
                width: 28
                height: 32
                Ui.AHIcon {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    theme: bar.theme
                    iconName: "notifications"
                    fallbackGlyph: "•"
                }
                Text {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    visible: bar.shell.notificationCount > 0
                    text: String(Math.min(9, bar.shell.notificationCount))
                    color: bar.theme.gold
                    font.family: bar.theme.numericFont
                    font.pixelSize: 9
                    font.bold: true
                }
                MouseArea {
                    id: attentionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.shell.openNotifications()
                }
                ToolTip.visible: attentionMouse.containsMouse
                ToolTip.text: bar.shell.notificationCount > 0 ? "Notifications" : "No notifications"
            }
        }
    }
}
