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
    property string dockMode: shell.preferences.dockMode || (shell.preferences.dockAutoHide ? "auto-hide" : "persistent")
    property bool dockEnabled: shell.preferences.dockEnabled && dockMode !== "disabled"
    property bool monitorFullscreen: monitor && monitor.activeWorkspace
        ? monitor.activeWorkspace.hasFullscreen : false
    property bool shelfVisible: dockMode === "persistent" || dockMode === "floating"
        || currentWindows.length === 0
        || (dockMode === "smart" && currentWindows.length < 2)
        || dockHover || contextOpen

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

    function windowsForClassAll(className) {
        var result = []
        for (var i = 0; i < allWindows.length; ++i)
            if (comparable(classFor(allWindows[i])) === comparable(className))
                result.push(allWindows[i])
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
        // Include open applications from other workspaces and monitors too.
        // They are not duplicated when pinned, but remain returnable from any
        // monitor through the gold location marker and the real window list.
        for (var j = 0; j < allWindows.length && result.length < 12; ++j) {
            var window = allWindows[j]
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
            var allClassWindows = windowsForClassAll(className)
            var detectedEntry = entryFor(className)
            result.push({
                key: "open:" + classKey,
                entry: detectedEntry,
                windows: allClassWindows,
                currentWindows: classWindows,
                pinned: false,
                label: groupLabel(detectedEntry, className),
                iconName: groupIconName(detectedEntry, className),
                elsewhere: Math.max(0, allClassWindows.length - classWindows.length)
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

    function windowLocation(window) {
        if (!window) return ""
        var workspace = window.workspace && window.workspace.id !== undefined
            ? String(window.workspace.id) : "?"
        var screen = window.monitor && window.monitor.name ? String(window.monitor.name) : "other monitor"
        return "workspace " + workspace + "  ·  " + screen
    }

    function addressFor(window) {
        var direct = String(window && window.address || "")
        if (/^0x[0-9a-fA-F]+$/.test(direct)) return direct
        var raw = window && window.lastIpcObject ? window.lastIpcObject : {}
        return String(raw.address || "")
    }

    function activateGroup(group) {
        var window = selectedWindow(group)
        if (window) {
            shell.activateWindow(window)
            return
        }
        if (group && group.entry) group.entry.execute()
    }

    function favoriteIndex(group) {
        if (!group || !group.entry) return -1
        return (shell.preferences.dockFavorites || []).indexOf(String(group.entry.id || ""))
    }

    function persistFavorites(next) {
        var clean = []
        for (var i = 0; i < next.length && clean.length < 8; ++i) {
            var id = String(next[i] || "").trim()
            if (id.length > 0 && clean.indexOf(id) < 0) clean.push(id)
        }
        shell.preferences.setValue("desktop", "dockFavorites", clean)
    }

    function togglePin(group) {
        if (!group || !group.entry || !group.entry.id) return
        var next = (shell.preferences.dockFavorites || []).slice()
        var index = next.indexOf(String(group.entry.id))
        if (index >= 0) next.splice(index, 1)
        else if (next.length < 8) next.push(String(group.entry.id))
        persistFavorites(next)
        closeContext()
    }

    function moveFavorite(group, delta) {
        var index = favoriteIndex(group)
        if (index < 0) return
        var next = (shell.preferences.dockFavorites || []).slice()
        var target = Math.max(0, Math.min(next.length - 1, index + delta))
        if (target === index) return
        var value = next.splice(index, 1)[0]
        next.splice(target, 0, value)
        persistFavorites(next)
        closeContext()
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

    function openContextForAddress(address) {
        var wanted = String(address || "")
        if (!/^0x[0-9a-fA-F]+$/.test(wanted)) return false
        for (var i = 0; i < groups.length; ++i) {
            var windows = groups[i].windows || []
            for (var j = 0; j < windows.length; ++j) {
                if (addressFor(windows[j]) === wanted) {
                    openContext(groups[i], width / 2)
                    return true
                }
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
        function openMenuForAddress(address: string): bool { return deck.openContextForAddress(address) }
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
        visible: dockEnabled && (dockMode === "auto-hide" || dockMode === "smart") && !monitorFullscreen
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
        visible: dockEnabled && !monitorFullscreen
        x: Math.max(18, (parent.width - width) / 2)
        y: shelfVisible ? parent.height - height - 22 : parent.height - 16
        width: Math.min(parent.width - 40, Math.max(250, 174 + deck.groups.length * 76))
        height: 94
        opacity: shelfVisible ? 1 : 0
        color: Qt.rgba(theme.inkDeep.r, theme.inkDeep.g, theme.inkDeep.b, 0.96)
        radius: 8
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
            width: 86
            height: 3
            color: theme.accent
        }
        Rectangle {
            x: 22
            width: parent.width - 44
            anchors.bottom: parent.bottom
            height: 1
            color: theme.hairline
        }
        Text {
            x: 22
            y: 7
            text: "APPLICATION FIELD"
            color: theme.muted
            font.family: theme.numericFont
            font.pixelSize: 8
            font.letterSpacing: 1.4
        }
        HoverHandler {
            id: shelfMouse
            onHoveredChanged: deck.dockHover = hovered
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 12
            anchors.bottomMargin: 4
            spacing: 6

            Item {
                width: 104
                height: parent.height
                Ui.AHIcon { x: 0; y: 26; width: 23; height: 23; theme: deck.theme; iconName: "system-search"; fallbackGlyph: "⌕" }
                Text { text: "APPS"; x: 31; y: 24; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 13; font.bold: true }
                Text { text: "Super + Space"; x: 31; y: 44; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 8 }
                Rectangle { x: 0; y: 72; width: 40; height: 2; color: theme.accent }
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
                        y: 10
                        width: 54
                        height: 52
                        color: parent.hovered ? theme.darkPlum : parent.active ? Qt.rgba(theme.panelRaised.r, theme.panelRaised.g, theme.panelRaised.b, 0.62) : "transparent"
                        border.color: parent.active ? theme.accent : parent.hovered ? theme.line : "transparent"
                        border.width: parent.active || parent.hovered ? 1 : 0
                        radius: 4
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 64
                        width: parent.active ? 32 : parent.hovered ? 20 : 10
                        height: parent.active ? 3 : 2
                        color: parent.active ? theme.glow : theme.accentAlt
                    }
                    Ui.AHIcon {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -8
                        width: 36
                        height: 36
                        theme: deck.theme
                        application: true
                        label: String(modelData.label || "Application")
                        iconName: String(modelData.iconName || modelData.icon || "")
                        fallbackIcon: "application-x-executable"
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 68
                        text: modelData.windows.length > 1 ? modelData.label + " · " + modelData.windows.length : modelData.label
                        color: parent.active ? theme.paper : theme.muted
                        font.family: theme.bodyFont
                        font.pixelSize: 10
                        font.bold: parent.active
                        elide: Text.ElideRight
                        width: 74
                        horizontalAlignment: Text.AlignHCenter
                    }
                    Rectangle {
                        visible: modelData.elsewhere > 0 && modelData.currentWindows.length === 0
                        x: 43
                        y: 15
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
                width: 66
                height: parent.height
                Ui.AHIcon { x: 0; y: 26; width: 23; height: 23; theme: deck.theme; iconName: "help-contents"; fallbackGlyph: "?" }
                Text { text: "HELP"; x: 31; y: 24; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 12; font.bold: true }
                Text { text: "Super+F1"; x: 31; y: 44; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 8 }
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
        width: Math.min(338, parent.width - 44)
        height: 390
        z: 30
        color: Qt.rgba(theme.inkDeep.r, theme.inkDeep.g, theme.inkDeep.b, 0.97)
        border.color: theme.accentAlt
        border.width: 1
        radius: 6

        Rectangle { x: 18; y: 0; width: 82; height: 3; color: theme.accent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Ui.AHIcon {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    theme: deck.theme
                    application: true
                    label: contextLabel
                    iconName: contextGroup ? String(contextGroup.iconName || "") : ""
                    fallbackIcon: "application-x-executable"
                    fallbackGlyph: "·"
                }
                Text { text: contextLabel.toUpperCase(); color: theme.paper; font.family: theme.displayFont; font.pixelSize: 16; font.bold: true; Layout.fillWidth: true; elide: Text.ElideRight }
                Text { text: "ESC"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 9 }
            }
            Text { text: contextGroup && contextGroup.windows.length > 0 ? contextGroup.windows.length + " open window" + (contextGroup.windows.length === 1 ? "" : "s") : "Not open on this monitor"; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 12; Layout.fillWidth: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Rectangle {
                    visible: !!(contextGroup && contextGroup.entry)
                    Layout.fillWidth: true; height: 28
                    color: contextGroup && contextGroup.pinned ? theme.panelRaised : "transparent"
                    border.color: contextGroup && contextGroup.pinned ? theme.accent : theme.line
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: contextGroup && contextGroup.pinned ? "UNPIN" : "PIN TO DOCK"
                        color: theme.paper; font.family: theme.numericFont; font.pixelSize: 9
                    }
                    MouseArea { anchors.fill: parent; onClicked: deck.togglePin(contextGroup) }
                }
                Rectangle {
                    visible: !!(contextGroup && contextGroup.pinned)
                    Layout.preferredWidth: 42; height: 28
                    color: "transparent"; border.color: theme.line; border.width: 1
                    Text { anchors.centerIn: parent; text: "←"; color: theme.paper; font.pixelSize: 14 }
                    MouseArea { anchors.fill: parent; onClicked: deck.moveFavorite(contextGroup, -1) }
                }
                Rectangle {
                    visible: !!(contextGroup && contextGroup.pinned)
                    Layout.preferredWidth: 42; height: 28
                    color: "transparent"; border.color: theme.line; border.width: 1
                    Text { anchors.centerIn: parent; text: "→"; color: theme.paper; font.pixelSize: 14 }
                    MouseArea { anchors.fill: parent; onClicked: deck.moveFavorite(contextGroup, 1) }
                }
            }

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
                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            spacing: 1
                            Text { width: parent.width; text: String(modelData.title || "Window"); color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 9; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                            Text { width: parent.width; text: deck.windowLocation(modelData); color: theme.muted; font.family: theme.numericFont; font.pixelSize: 7; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                        }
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
