import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import "./ui" as Ui

// ApplicationDeck is a per-monitor, non-exclusive interaction surface. It
// keeps only its shelf and its context menu interactive; the rest of the
// transparent layer deliberately gives pointer input back to applications.
Item {
    id: deck

    required property var shell
    required property var theme
    required property var monitor

    property int refreshToken: 0
    property bool dockHover: false
    property bool contextOpen: false
    property real contextX: 0
    property var contextGroup: null
    property string contextLabel: ""
    property var shelfItem: shelf
    property var contextItem: contextMenu
    property var edgeItem: edgeReveal
    focus: contextOpen
    property bool monitorFullscreen: monitor && monitor.activeWorkspace
        ? monitor.activeWorkspace.hasFullscreen : false
    property bool shelfVisible: !shell.preferences.dockAutoHide
        || currentWindows.length === 0 || dockHover || contextOpen

    property var allWindows: {
        var ignored = refreshToken
        var result = []
        var workspaces = Hyprland.workspaces.values
        for (var i = 0; i < workspaces.length; ++i) {
            var workspace = workspaces[i]
            if (!workspace || !workspace.toplevels) continue
            var values = workspace.toplevels.values
            for (var j = 0; j < values.length; ++j) {
                if (values[j] && values[j].mapped !== false) result.push(values[j])
            }
        }
        return result
    }

    property var currentWindows: {
        var result = []
        var workspaces = Hyprland.workspaces.values
        for (var i = 0; i < workspaces.length; ++i) {
            var workspace = workspaces[i]
            if (!workspace || !workspace.monitor || !monitor
                    || workspace.monitor.name !== monitor.name)
                continue
            var values = workspace.toplevels ? workspace.toplevels.values : []
            for (var j = 0; j < values.length; ++j) {
                if (values[j] && values[j].mapped !== false) result.push(values[j])
            }
        }
        return result
    }

    function comparable(value) {
        return String(value || "").toLowerCase()
            .replace(/\.desktop$/, "")
            .replace(/[^a-z0-9]/g, "")
    }

    function appIdFor(window) {
        var raw = window && window.lastIpcObject ? window.lastIpcObject : {}
        var wayland = window && window.wayland ? window.wayland : null
        return String(wayland && wayland.appId
                      || raw.class || raw.initialClass || "")
    }

    function classFor(window) {
        return appIdFor(window)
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

    function entryMatches(entry, window) {
        if (!entry || !window) return false
        var windowClass = comparable(classFor(window))
        if (windowClass.length === 0) return false
        var variants = [entry.id, entry.name, entry.startupClass]
        for (var i = 0; i < variants.length; ++i) {
            var normalized = comparable(variants[i])
            if (normalized.length > 0 && (normalized === windowClass
                    || normalized.endsWith(windowClass) || windowClass.endsWith(normalized)))
                return true
        }
        return false
    }

    function windowsForEntry(entry, source) {
        var result = []
        var values = source || allWindows
        for (var i = 0; i < values.length; ++i)
            if (entryMatches(entry, values[i])) result.push(values[i])
        return result
    }

    function windowsForClass(className) {
        var result = []
        for (var i = 0; i < currentWindows.length; ++i)
            if (comparable(classFor(currentWindows[i])) === comparable(className))
                result.push(currentWindows[i])
        return result
    }

    function groupLabel(entry, className) {
        if (entry && entry.name) return String(entry.name)
        if (className.length > 0) return className
        return "Application"
    }

    function groupIconName(entry, className) {
        return entry ? String(entry.icon || "") : String(className || "")
    }

    property var groups: {
        var ignored = refreshToken
        var result = []
        var favoriteIds = shell.preferences.dockFavorites || []
        var favoriteEntries = []
        for (var i = 0; i < favoriteIds.length && result.length < 8; ++i) {
            var entry = entryFor(favoriteIds[i])
            if (!entry || entry.noDisplay) continue
            var all = windowsForEntry(entry, allWindows)
            var current = windowsForEntry(entry, currentWindows)
            result.push({
                key: "favorite:" + entry.id,
                entry: entry,
                windows: all,
                currentWindows: current,
                pinned: true,
                label: groupLabel(entry, ""),
                iconName: groupIconName(entry, ""),
                elsewhere: Math.max(0, all.length - current.length)
            })
            favoriteEntries.push(entry)
        }

        if (!shell.preferences.dockShowOpenWindows) return result

        var seen = []
        for (var j = 0; j < currentWindows.length && result.length < 10; ++j) {
            var window = currentWindows[j]
            var className = classFor(window)
            if (className.length === 0) continue
            var entryMatch = null
            for (var k = 0; k < favoriteEntries.length; ++k) {
                if (entryMatches(favoriteEntries[k], window)) {
                    entryMatch = favoriteEntries[k]
                    break
                }
            }
            if (entryMatch) continue
            var classKey = comparable(className)
            if (seen.indexOf(classKey) >= 0) continue
            seen.push(classKey)
            var classWindows = windowsForClass(className)
            result.push({
                key: "open:" + classKey,
                entry: null,
                windows: classWindows,
                currentWindows: classWindows,
                pinned: false,
                label: groupLabel(null, className),
                iconName: groupIconName(null, className),
                elsewhere: 0
            })
        }
        return result
    }

    property var workspaceChoices: {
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

    function selectedWindow(group) {
        if (!group || !group.windows || group.windows.length === 0) return null
        for (var i = 0; i < group.windows.length; ++i)
            if (group.windows[i].activated) return group.windows[i]
        return group.windows[0]
    }

    function activateGroup(group) {
        var window = selectedWindow(group)
        if (window) {
            shell.activateWindow(window)
            return
        }
        if (group && group.entry) group.entry.execute()
    }

    function launchGroup(group) {
        if (group && group.entry) group.entry.execute()
        closeContext()
    }

    function openContext(group, x) {
        contextGroup = group
        contextLabel = group ? group.label : "Application"
        contextX = Math.max(22, Math.min(width - 342, Number(x) - 154))
        contextOpen = true
        forceActiveFocus()
    }

    function openContextForLabel(label) {
        var wanted = comparable(label)
        for (var i = 0; i < groups.length; ++i) {
            if (comparable(groups[i].label) === wanted) {
                openContext(groups[i], width / 2)
                return true
            }
        }
        return false
    }

    function closeContext() {
        contextOpen = false
        contextGroup = null
        contextLabel = ""
    }

    onMonitorFullscreenChanged: if (monitorFullscreen) closeContext()

    function contextWindow() {
        return selectedWindow(contextGroup)
    }

    function closeContextWindow() {
        var window = contextWindow()
        if (window) shell.closeWindow(window)
        closeContext()
    }

    function toggleContextFloat() {
        var window = contextWindow()
        if (window) shell.toggleWindowFloating(window)
        closeContext()
    }

    function toggleContextFullscreen() {
        var window = contextWindow()
        if (window) shell.toggleWindowFullscreen(window)
        closeContext()
    }

    function moveContextWorkspace(id) {
        var window = contextWindow()
        if (window) shell.moveWindowToWorkspace(window, id)
        closeContext()
    }

    function moveContextMonitor(name) {
        var window = contextWindow()
        if (window) shell.moveWindowToMonitor(window, name)
        closeContext()
    }

    Keys.onEscapePressed: function(event) {
        if (contextOpen) {
            closeContext()
            event.accepted = true
        }
    }

    // This small IPC hook is intended for automated validation and recovery
    // tooling; the normal user path is right-click or press-and-hold on a
    // shelf item.
    IpcHandler {
        target: "after-hours-dock-" + (deck.monitor ? deck.monitor.name : "unknown")
        function openMenu(): void {
            if (deck.groups.length > 0) deck.openContext(deck.groups[0], deck.width / 2)
        }
        function openMenuFor(label: string): void { deck.openContextForLabel(label) }
        function closeMenu(): void { deck.closeContext() }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            var changes = ["openwindow", "closewindow", "movewindow", "movewindowv2",
                           "changefloatingmode", "fullscreen", "workspace", "workspacev2",
                           "activewindow", "activewindowv2", "focusedmon", "urgent"]
            if (changes.indexOf(event.name) >= 0) {
                refreshToken += 1
                if (contextGroup && contextGroup.windows.length === 0) closeContext()
            }
        }
    }

    Rectangle {
        id: edgeReveal
        visible: shell.preferences.dockAutoHide && !monitorFullscreen
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 12
        color: "transparent"
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: deck.dockHover = true
            onExited: if (!shelfMouse.containsMouse) deck.dockHover = false
        }
    }

    Rectangle {
        id: shelf
        visible: !monitorFullscreen
        x: Math.max(18, (parent.width - width) / 2)
        y: shelfVisible ? parent.height - height - 24 : parent.height - 18
        width: Math.min(parent.width - 40, Math.max(250, 174 + deck.groups.length * 76))
        height: 88
        opacity: shelfVisible ? 1 : 0
        color: theme.inkDeep
        radius: 22
        border.color: theme.line
        border.width: 1
        z: 10

        Behavior on y {
            enabled: theme.motionEnabled
            NumberAnimation { duration: Math.max(90, theme.motionDuration); easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            enabled: theme.motionEnabled
            NumberAnimation { duration: Math.max(90, theme.motionDuration); easing.type: Easing.OutCubic }
        }

        Rectangle {
            x: 24
            y: 0
            width: 64
            height: 2
            color: theme.accent
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 18
            height: 1
            color: theme.hairline
        }
        HoverHandler {
            id: shelfMouse
            onHoveredChanged: deck.dockHover = hovered
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            spacing: 8

            Item {
                width: 112
                height: parent.height
                Ui.AHIcon { x: 0; y: 17; width: 24; height: 24; theme: deck.theme; iconName: "system-search"; fallbackGlyph: "⌕" }
                Text { text: "Applications"; x: 32; y: 18; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 13; font.bold: true }
                Text { text: "Super + Space"; x: 32; y: 40; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9 }
                Rectangle { x: 0; y: 68; width: 42; height: 2; color: theme.accent }
                MouseArea {
                    id: searchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { deck.closeContext(); shell.toggleLauncher() }
                }
                ToolTip.visible: searchMouse.containsMouse
                ToolTip.text: "Search applications  ·  Super+Space"
            }

            Rectangle { width: 1; height: 42; y: 21; color: theme.line }

            Repeater {
                model: deck.groups
                delegate: Item {
                    required property var modelData
                    required property int index
                    width: 76
                    height: parent.height
                    property bool active: modelData.windows && modelData.windows.some(function(window) { return window.activated })
                    property bool hovered: groupMouse.containsMouse

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12
                        width: 54
                        height: 50
                        color: parent.hovered ? theme.darkPlum : "transparent"
                        border.color: parent.active ? theme.accent : parent.hovered ? theme.line : "transparent"
                        border.width: parent.active || parent.hovered ? 1 : 0
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 66
                        width: parent.active ? 32 : parent.hovered ? 20 : 10
                        height: 2
                        color: parent.active ? theme.glow : theme.accentAlt
                    }
                    Ui.AHIcon {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -8
                        width: 32
                        height: 32
                        theme: deck.theme
                        application: true
                        label: String(modelData.label || "Application")
                        iconName: String(modelData.iconName || modelData.icon || "")
                        fallbackIcon: "application-x-executable"
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 70
                        text: modelData.windows.length > 1 ? modelData.label + " · " + modelData.windows.length : modelData.label
                        color: parent.active ? theme.paper : theme.muted
                        font.family: theme.bodyFont
                        font.pixelSize: 11
                        font.bold: parent.active
                        elide: Text.ElideRight
                        width: 74
                        horizontalAlignment: Text.AlignHCenter
                    }
                    Rectangle {
                        visible: modelData.elsewhere > 0 && modelData.currentWindows.length === 0
                        x: 43
                        y: 13
                        width: 8
                        height: 8
                        radius: 4
                        color: theme.gold
                    }
                    MouseArea {
                        id: groupMouse
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) deck.openContext(modelData, mapToItem(deck, width / 2, 0).x)
                            else deck.activateGroup(modelData)
                        }
                        onPressAndHold: deck.openContext(modelData, mapToItem(deck, width / 2, 0).x)
                    }
                    ToolTip.visible: groupMouse.containsMouse
                    ToolTip.text: modelData.label + (modelData.windows.length > 0 ? "  ·  click to focus, right-click for actions" : "  ·  click to open")
                }
            }

            Item {
                width: 76
                height: parent.height
                Ui.AHIcon { x: 0; y: 17; width: 24; height: 24; theme: deck.theme; iconName: "help-contents"; fallbackGlyph: "?" }
                Text { text: "Guide"; x: 32; y: 18; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 13; font.bold: true }
                Text { text: "Super+F1"; x: 32; y: 40; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
                MouseArea {
                    id: guideMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { deck.closeContext(); shell.toggleHelp() }
                }
                ToolTip.visible: guideMouse.containsMouse
                ToolTip.text: "Field guide  ·  Super+F1"
            }
        }
    }

    MouseArea {
        visible: contextOpen && !monitorFullscreen
        anchors.fill: parent
        z: 20
        onClicked: deck.closeContext()
    }

    Rectangle {
        id: contextMenu
        visible: contextOpen && !monitorFullscreen
        x: contextX
        y: Math.max(24, shelf.y - height - 12)
        width: Math.min(320, parent.width - 44)
        height: 390
        z: 30
        color: theme.plum
        border.color: theme.accentAlt
        border.width: 1
        radius: 14

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text { text: contextLabel.toUpperCase(); color: theme.paper; font.family: theme.displayFont; font.pixelSize: 16; font.bold: true; Layout.fillWidth: true; elide: Text.ElideRight }
                Text { text: "ESC"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9 }
            }
            Text { text: contextGroup && contextGroup.windows.length > 0 ? contextGroup.windows.length + " open window" + (contextGroup.windows.length === 1 ? "" : "s") : "Not open on this monitor"; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 12; Layout.fillWidth: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: contextGroup ? contextGroup.windows.slice(0, 4) : []
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 28
                        color: modelData.activated ? theme.panelRaised : "transparent"
                        border.color: modelData.activated ? theme.accent : theme.line
                        border.width: 1
                        Text { anchors.centerIn: parent; width: parent.width - 8; text: String(modelData.title || "Window"); color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 9; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                        MouseArea { anchors.fill: parent; onClicked: { shell.activateWindow(modelData); deck.closeContext() } }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Rectangle {
                    Layout.fillWidth: true; height: 32; color: theme.accent; radius: 8
                    Text { anchors.centerIn: parent; text: "FOCUS"; color: theme.inkDeep; font.family: theme.numericFont; font.pixelSize: 10; font.bold: true }
                    MouseArea { anchors.fill: parent; onClicked: { deck.activateGroup(contextGroup); deck.closeContext() } }
                }
                Rectangle {
                    visible: !!(contextGroup && contextGroup.entry)
                    Layout.fillWidth: true; height: 32; color: "transparent"; border.color: theme.line; border.width: 1; radius: 8
                    Text { anchors.centerIn: parent; text: "NEW"; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 10 }
                    MouseArea { anchors.fill: parent; onClicked: deck.launchGroup(contextGroup) }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Rectangle { Layout.fillWidth: true; height: 28; color: "transparent"; border.color: theme.line; border.width: 1; radius: 7
                    Text { anchors.centerIn: parent; text: "CLOSE"; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 9 }
                    MouseArea { anchors.fill: parent; onClicked: deck.closeContextWindow() }
                }
                Rectangle { Layout.fillWidth: true; height: 28; color: "transparent"; border.color: theme.line; border.width: 1; radius: 7
                    Text { anchors.centerIn: parent; text: "FLOAT / TILE"; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 9 }
                    MouseArea { anchors.fill: parent; onClicked: deck.toggleContextFloat() }
                }
                Rectangle { Layout.fillWidth: true; height: 28; color: "transparent"; border.color: theme.line; border.width: 1; radius: 7
                    Text { anchors.centerIn: parent; text: "FULL"; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 9 }
                    MouseArea { anchors.fill: parent; onClicked: deck.toggleContextFullscreen() }
                }
            }

            Text { text: "MOVE TO WORKSPACE"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9; Layout.fillWidth: true }
            Flow {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: deck.workspaceChoices
                    delegate: Rectangle {
                        required property int modelData
                        width: 36; height: 28; color: "transparent"; border.color: theme.line; border.width: 1; radius: 6
                        Text { anchors.centerIn: parent; text: String(modelData).padStart(2, "0"); color: theme.paper; font.family: theme.numericFont; font.pixelSize: 10 }
                        MouseArea { anchors.fill: parent; onClicked: deck.moveContextWorkspace(modelData) }
                    }
                }
            }

            Text { text: "MOVE TO MONITOR"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9; Layout.fillWidth: true }
            Row {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: Quickshell.screens
                    delegate: Rectangle {
                        required property var modelData
                        visible: !!modelData.name && (!deck.monitor || modelData.name !== deck.monitor.name)
                        width: 78; height: 26; color: "transparent"; border.color: theme.line; border.width: 1; radius: 6
                        Text { anchors.centerIn: parent; text: modelData.name; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 8; elide: Text.ElideRight }
                        MouseArea { anchors.fill: parent; onClicked: deck.moveContextMonitor(modelData.name) }
                    }
                }
            }
        }
    }
}
