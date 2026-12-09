import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Widgets

import "./" as Local

// A real layer-shell surface for the visual study. It deliberately keeps the
// service models small and shared: no helper daemon, no fake app list and no
// permanent audio analyser are introduced by this experiment.
Item {
    id: surface

    required property var screen
    required property string scenario
    required property string assetRoot
    required property var preferences
    required property var controller
    property string surfaceRole: "overlay"

    Local.NextTokens { id: t }

    property bool primary: screen && Number(screen.x) <= 0
    property bool launcherOpen: scenario === "launcher"
    property bool controlsOpen: scenario === "controls"
    property bool mediaOpen: scenario === "media"
    property bool overviewOpen: scenario === "overview"
    property bool desktopRole: surfaceRole === "desktop"
    property bool barRole: surfaceRole === "bar"
    property bool dockRole: surfaceRole === "dock"
    property bool overlayRole: surfaceRole === "overlay"
    property bool fullRole: surfaceRole === "full"
    property bool modalActive: overlayRole || (fullRole && scenario !== "empty")
    property bool currentWorkspaceClear: !screen || !screen.activeWorkspace
        || !screen.activeWorkspace.toplevels
        || screen.activeWorkspace.toplevels.values.length === 0
    property bool showAmbient: (desktopRole || fullRole || overlayRole)
        && (scenario !== "empty" || currentWorkspaceClear)
    property bool showRail: barRole || fullRole
    property bool showDock: (dockRole || fullRole)
        && preferences.dockEnabled && preferences.dockMode !== "disabled"
    readonly property var interactionRegion: barRole ? topRail : dockRole ? dock : null
    readonly property var railRegionItem: topRail
    readonly property var dockRegionItem: dock
    property bool showLegend: Quickshell.env("AFTER_HOURS_NEXT_LEGEND") === "1"
    property bool paintWallpaper: Quickshell.env("AFTER_HOURS_NEXT_PAINT_WALLPAPER") === "1"
    property bool hasFocus: Hyprland.focusedMonitor
        && screen && Hyprland.focusedMonitor.name === screen.name
    property int refreshToken: 0
    property string query: ""
    property string hoverLabel: ""
    property string bgName: {
        var side = primary ? "left" : "right"
        var custom = side === "left" ? preferences.backgroundLeft : preferences.backgroundRight
        if (preferences.backgroundSet === "custom" && custom.length > 0) return custom
        var setName = preferences.backgroundSet
        if (setName === "nocturne-field") return "nocturne-" + side + ".png"
        if (setName === "nocturne-litho") return "nocturne-litho-" + side + ".png"
        return "pigment-room-" + side + ".png"
    }
    property var applicationValues: DesktopEntries.applications.values
    property var favoriteIds: preferences.dockFavorites
    property var sink: Pipewire.defaultAudioSink
    property var source: Pipewire.defaultAudioSource
    property var players: Mpris.players.values

    property string timeText: Qt.formatDateTime(clock.date, "HH:mm")
    property string dateText: Qt.formatDateTime(clock.date, "ddd  dd MMM")
    property real outputVolume: sink && sink.audio ? sink.audio.volume : 0
    property bool outputMuted: sink && sink.audio ? sink.audio.muted : false
    property string audioSummary: !sink || !sink.audio ? "Audio unavailable"
        : outputMuted ? "Muted" : "Output  " + Math.round(outputVolume * 100) + "%"

    property var workspaceIds: {
        var ignored = refreshToken
        var ids = []
        var values = Hyprland.workspaces.values
        for (var i = 0; i < values.length; ++i) {
            var id = Number(values[i].id)
            if (isFinite(id) && id > 0 && ids.indexOf(id) < 0) ids.push(id)
        }
        ids.sort(function(a, b) { return a - b })
        return ids.length > 0 ? ids : [1]
    }

    property var allWindows: {
        var ignored = refreshToken
        var result = []
        var workspaces = Hyprland.workspaces.values
        for (var i = 0; i < workspaces.length; ++i) {
            var workspace = workspaces[i]
            if (!workspace || !workspace.toplevels) continue
            var values = workspace.toplevels.values
            for (var j = 0; j < values.length; ++j)
                if (values[j] && values[j].mapped !== false) result.push(values[j])
        }
        return result
    }

    property var windowCards: {
        var ignored = refreshToken
        var result = []
        for (var i = 0; i < allWindows.length; ++i) {
            var window = allWindows[i]
            var id = appIdFor(window)
            var entry = entryFor(id)
            result.push({
                window: window,
                label: entry && entry.name ? String(entry.name) : id,
                detail: String(window.title || window.initialTitle || "Window"),
                icon: entry && entry.icon ? String(entry.icon) : id,
                workspace: window.workspace && window.workspace.id !== undefined
                    ? String(window.workspace.id) : "—",
                monitor: window.monitor && window.monitor.name
                    ? String(window.monitor.name) : "—",
                focused: !!window.activated,
                floating: !!window.floating
            })
        }
        return result
    }

    property var appGroups: {
        var ignored = refreshToken
        var result = []
        var seen = []
        for (var i = 0; i < allWindows.length; ++i) {
            var window = allWindows[i]
            var id = appIdFor(window)
            var key = comparable(id)
            if (key.length === 0 || seen.indexOf(key) >= 0) continue
            seen.push(key)
            var entry = entryFor(id)
            var groupWindows = []
            for (var j = 0; j < allWindows.length; ++j)
                if (comparable(appIdFor(allWindows[j])) === key) groupWindows.push(allWindows[j])
            result.push({
                id: id,
                entry: entry,
                label: entry && entry.name ? String(entry.name) : id,
                icon: entry && entry.icon ? String(entry.icon) : id,
                windows: groupWindows
            })
        }
        return result
    }

    property var dockGroups: {
        var ignored = refreshToken
        var result = []
        var pinned = []
        for (var i = 0; i < favoriteIds.length; ++i) {
            var entry = entryFor(favoriteIds[i])
            if (!entry || entry.noDisplay) continue
            pinned.push(comparable(entry.id))
            var windows = windowsForEntry(entry)
            result.push({
                id: String(entry.id),
                entry: entry,
                label: String(entry.name || entry.id),
                icon: String(entry.icon || entry.id),
                windows: windows,
                pinned: true,
                active: hasFocusedWindow(windows)
            })
        }
        if (!preferences.dockShowOpenWindows) return result
        for (var j = 0; j < appGroups.length; ++j) {
            var group = appGroups[j]
            if (pinned.indexOf(comparable(group.id)) >= 0) continue
            result.push({
                id: group.id,
                entry: group.entry,
                label: group.label,
                icon: group.icon,
                windows: group.windows,
                pinned: false,
                active: hasFocusedWindow(group.windows)
            })
        }
        return result
    }

    property var filteredApps: {
        var ignored = applicationValues
        var needle = String(query || "").toLowerCase().trim()
        var values = applicationValues || []
        var result = []
        for (var i = 0; i < values.length && result.length < 8; ++i) {
            var entry = values[i]
            if (!entry || entry.noDisplay) continue
            var haystack = [entry.name, entry.genericName, entry.comment, entry.id]
                .join(" ").toLowerCase()
            if (needle.length === 0 || haystack.indexOf(needle) >= 0) result.push(entry)
        }
        return result
    }

    property var activePlayer: {
        var values = Mpris.players.values
        for (var i = 0; i < values.length; ++i)
            if (values[i] && values[i].isPlaying) return values[i]
        return values.length > 0 ? values[0] : null
    }

    function comparable(value) {
        return String(value || "").toLowerCase().replace(/\.desktop$/, "")
            .replace(/[^a-z0-9]/g, "")
    }

    function appIdFor(window) {
        var raw = window && window.lastIpcObject ? window.lastIpcObject : {}
        var wayland = window && window.wayland ? window.wayland : null
        return String(wayland && wayland.appId || raw.class || raw.initialClass || "")
    }

    function entryFor(value) {
        var id = String(value || "")
        if (id.length === 0) return null
        var entry = null
        try { entry = DesktopEntries.byId(id) } catch (error) {}
        if (!entry) {
            try { entry = DesktopEntries.heuristicLookup(id) } catch (error2) {}
        }
        if (entry) return entry
        var wanted = comparable(id)
        var values = applicationValues || []
        for (var i = 0; i < values.length; ++i) {
            var candidate = values[i]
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
        var wanted = comparable(appIdFor(window))
        var variants = [entry.id, entry.name, entry.startupClass]
        for (var i = 0; i < variants.length; ++i) {
            var normalized = comparable(variants[i])
            if (normalized.length > 0 && (normalized === wanted
                    || normalized.endsWith(wanted) || wanted.endsWith(normalized))) return true
        }
        return false
    }

    function focusedWindow() {
        for (var i = 0; i < allWindows.length; ++i)
            if (allWindows[i] && allWindows[i].activated) return allWindows[i]
        return null
    }

    function focusedLabel() {
        var window = focusedWindow()
        if (!window) return ""
        var entry = entryFor(appIdFor(window))
        return entry && entry.name ? String(entry.name) : String(appIdFor(window) || "Application")
    }

    function windowsForEntry(entry) {
        var result = []
        for (var i = 0; i < allWindows.length; ++i)
            if (entryMatches(entry, allWindows[i])) result.push(allWindows[i])
        return result
    }

    function hasFocusedWindow(values) {
        for (var i = 0; i < values.length; ++i)
            if (values[i] && values[i].activated) return true
        return false
    }

    function launch(entry) {
        if (entry && entry.execute) entry.execute()
    }

    function activateWindow(window) {
        if (!window) return
        var address = String(window.address || "")
        if (!/^0x[0-9a-fA-F]+$/.test(address)) return
        if (window.activate) window.activate()
        else Hyprland.dispatch("focuswindow address:" + address)
    }

    function activateGroup(group) {
        if (!group) return
        if (group.windows && group.windows.length > 0) {
            for (var i = 0; i < group.windows.length; ++i)
                if (group.windows[i].activated) { activateWindow(group.windows[i]); return }
            activateWindow(group.windows[0])
            return
        }
        launch(group.entry)
    }

    function focusWorkspace(id) {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + Number(id) + " })")
        else Hyprland.dispatch("workspace " + Number(id))
    }

    function setScenario(next) {
        if (controller && controller.setScenario) controller.setScenario(next)
        else surface.scenario = next
        if (next !== "launcher") query = ""
        if (next === "launcher") launcherInput.forceActiveFocus()
    }

    function toggleMute() {
        if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
    }

    function setVolume(value) {
        if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(1.5, value))
    }

    function togglePlayback() {
        if (activePlayer && activePlayer.canTogglePlaying) activePlayer.togglePlaying()
    }

    function formatLength(seconds) {
        var value = Math.max(0, Number(seconds) || 0)
        var minutes = Math.floor(value / 60)
        var rest = Math.floor(value % 60)
        return minutes + ":" + (rest < 10 ? "0" : "") + rest
    }

    function imageSource(name) {
        var value = String(name || "")
        if (value.indexOf("file://") === 0) return value
        if (value.indexOf("/") === 0) return "file://" + value
        return assetRoot.length > 0 ? "file://" + assetRoot + "/backgrounds/" + value : ""
    }

    Keys.onEscapePressed: function(event) {
        if (surface.scenario !== "empty") {
            surface.setScenario("empty")
            event.accepted = true
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            var watched = ["openwindow", "closewindow", "movewindow", "workspace",
                           "workspacev2", "activewindow", "activewindowv2", "focusedmon",
                           "fullscreen", "urgent"]
            if (watched.indexOf(event.name) >= 0) surface.refreshToken += 1
        }
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            surface.applicationValues = DesktopEntries.applications.values
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: surface.modalActive || (surface.showAmbient && surface.paintWallpaper)
        color: surface.scenario === "empty" && surface.paintWallpaper ? t.night : "transparent"
    }

    Image {
        anchors.fill: parent
        // The distributable launcher delegates wallpaper ownership to the
        // existing Hyprpaper helper. This opt-in path is useful for isolated
        // captures but avoids keeping two full-screen image layers resident.
        visible: surface.showAmbient && surface.paintWallpaper
        source: surface.imageSource(surface.bgName)
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: surface.scenario === "empty" ? 0.88 : 0.05
    }

    Rectangle {
        anchors.fill: parent
        visible: surface.modalActive || (surface.showAmbient && surface.paintWallpaper)
        color: Qt.rgba(0.06, 0.045, 0.075,
                        surface.scenario === "empty" ? 0.32
                        : (surface.scenario === "launcher" || surface.scenario === "controls" || surface.scenario === "media") ? 0.48 : 0.06)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.04, 0.03, 0.06, surface.scenario === "empty" ? 0.62 : 0.04) }
            GradientStop { position: 0.62; color: Qt.rgba(0.06, 0.04, 0.07, surface.scenario === "empty" ? 0.18 : 0.02) }
            GradientStop { position: 1.0; color: Qt.rgba(0.03, 0.025, 0.04, surface.scenario === "empty" ? 0.72 : 0.08) }
        }
    }

    // Static composition marks: a few large planes give the empty desktop a
    // physical sense without adding a permanent renderer or an animation.
    Rectangle {
        visible: surface.showAmbient && surface.paintWallpaper
        x: -80; y: parent.height * 0.56; width: parent.width * 0.68; height: 190
        rotation: -7
        color: Qt.rgba(t.plum.r, t.plum.g, t.plum.b, surface.scenario === "empty" ? 0.42 : 0.08)
    }
    Rectangle {
        visible: surface.showAmbient && surface.paintWallpaper
        x: parent.width * 0.52; y: parent.height * 0.18; width: parent.width * 0.55; height: 130
        rotation: 8
        color: Qt.rgba(t.amber.r, t.amber.g, t.amber.b, surface.scenario === "empty" ? 0.07 : 0.018)
    }
    Rectangle {
        visible: surface.showAmbient && surface.paintWallpaper
        x: parent.width * 0.20; y: parent.height * 0.16; width: 1; height: parent.height * 0.62
        rotation: 14
        color: Qt.rgba(1, 1, 1, 0.055)
    }

    // Transient surfaces own the screen only while open. The dimmed area is
    // a close target, while the bar, dock and normal applications remain
    // outside this surface's input policy.
    MouseArea {
        visible: surface.modalActive
        anchors.fill: parent
        z: 1
        onClicked: surface.setScenario("empty")
    }

    // Compact top rail. It is a line of related instruments, not three equal
    // cards; the middle remains open for the focused application.
    Rectangle {
        id: topRail
        visible: surface.showRail
        z: 10
        x: 20; y: 16; width: parent.width - 40; height: t.railHeight
        radius: 11
        color: t.glass
        border.color: Qt.rgba(0.95, 0.82, 0.68, 0.22)
        border.width: 1

        Rectangle { x: 0; y: 0; width: 116; height: 2; color: t.amber; radius: 1 }

        Row {
            x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 14
            visible: surface.primary
            Text { text: "AFTER HOURS"; color: t.ink; font.family: t.monoFace; font.pixelSize: 10; font.letterSpacing: 1.6 }
            Text { text: "·"; color: t.amber; font.pixelSize: 14 }
        }
        Text {
            x: surface.primary ? 174 : 18
            anchors.verticalCenter: parent.verticalCenter
            text: surface.hasFocus
                ? (surface.focusedLabel().length > 0 ? surface.focusedLabel() : "OPEN DESKTOP")
                : "SECOND DISPLAY"
            color: t.inkSoft; font.family: t.bodyFace; font.pixelSize: 12; font.bold: surface.hasFocus; elide: Text.ElideRight
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            visible: preferences.showWorkspaces
            Repeater {
                model: surface.workspaceIds
                delegate: Item {
                    required property var modelData
                    width: 30; height: 28
                    property bool active: !!(surface.screen && surface.screen.activeWorkspace
                        && Number(surface.screen.activeWorkspace.id) === Number(modelData))
                    Text {
                        anchors.centerIn: parent
                        text: Number(modelData) < 10 ? "0" + modelData : modelData
                        color: parent.active ? t.ink : t.inkFaint
                        font.family: t.monoFace; font.pixelSize: 11
                        font.bold: parent.active
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.active ? 18 : 0; height: 2; color: t.apricot; radius: 1
                    }
                    MouseArea { anchors.fill: parent; onClicked: surface.focusWorkspace(modelData) }
                }
            }
        }

        Row {
            anchors.right: parent.right; anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter; spacing: 13
            Text { visible: preferences.showMedia; text: surface.audioSummary; color: t.inkSoft; font.family: t.monoFace; font.pixelSize: 9 }
            Text { visible: preferences.showClock; text: surface.timeText; color: t.ink; font.family: t.monoFace; font.pixelSize: 13; font.bold: true }
            Text { visible: preferences.showClock; text: surface.dateText; color: t.inkSoft; font.family: t.monoFace; font.pixelSize: 9 }
        }

        MouseArea {
            x: parent.width - 200; width: 184; height: parent.height
            onClicked: surface.setScenario("controls")
            hoverEnabled: true
            onEntered: surface.hoverLabel = "Audio and session"
            onExited: surface.hoverLabel = ""
        }
    }

    // The empty state gives the artwork room, but its information is real:
    // time, current workspace, player state and callable actions.
    Item {
        id: emptyComposition
        visible: (surface.desktopRole || surface.fullRole)
            && surface.scenario === "empty" && surface.currentWorkspaceClear
        anchors.fill: parent

        Text {
            x: 62; y: parent.height * 0.27
            text: primary ? "A ROOM FOR THE NEXT THING" : "THE OTHER SIDE OF THE DESK"
            color: t.amber; font.family: t.monoFace; font.pixelSize: 10; font.letterSpacing: 2.2
        }
        Text {
            x: 56; y: parent.height * 0.31
            text: primary ? surface.timeText : surface.dateText
            color: t.ink; font.family: t.displayFace; font.pixelSize: primary ? 74 : 62
            font.bold: true
        }
        Text {
            x: 64; y: parent.height * 0.44
            text: activePlayer ? String(activePlayer.trackTitle || "Playing")
                                  + "  /  " + String(activePlayer.trackArtist || "Unknown artist")
                : "No player is active"
            color: t.inkSoft; font.family: t.bodyFace; font.pixelSize: 16
        }
        Rectangle { x: 64; y: parent.height * 0.49; width: 96; height: 2; color: t.apricot; radius: 1 }
        Text {
            x: 64; y: parent.height * 0.53
            text: "Click the shelf to open a tool · Super + Space searches"
            color: t.inkFaint; font.family: t.monoFace; font.pixelSize: 10
        }

        Rectangle {
            x: parent.width * 0.54; y: parent.height * 0.28
            width: Math.min(470, parent.width * 0.30); height: 176
            radius: 2; rotation: -1.2
            color: Qt.rgba(0.96, 0.91, 0.83, 0.92)
            border.color: Qt.rgba(0.16, 0.10, 0.12, 0.22); border.width: 1
            Text { x: 24; y: 20; text: "TODAY"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 10; font.letterSpacing: 1.7 }
            Text { x: 24; y: 52; text: surface.dateText; color: t.paperInk; font.family: t.displayFace; font.pixelSize: 28; font.bold: true }
            Text { x: 24; y: 101; text: surface.hasFocus ? "Workspace in focus" : "Secondary display"; color: t.paperSoft; font.family: t.bodyFace; font.pixelSize: 13 }
            Text { anchors.right: parent.right; anchors.rightMargin: 24; y: 101; text: surface.screen && surface.screen.name ? surface.screen.name : "display"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 10 }
            Rectangle { x: 24; y: 133; width: 108; height: 2; color: t.apricot }
        }
    }

    // Real applications and windows are shown as a light spatial register,
    // not as fake screenshots. It remains useful even with heterogeneous app
    // identifiers because the shared resolver uses DesktopEntries metadata.
    Item {
        id: appsComposition
        visible: surface.modalActive && (surface.scenario === "apps" || surface.scenario === "overview")
        anchors.fill: parent
        z: 2

        Text { x: 54; y: 100; text: surface.scenario === "overview" ? "WINDOW OVERVIEW" : "CURRENT WORK"; color: t.amber; font.family: t.monoFace; font.pixelSize: 10; font.letterSpacing: 2.0 }
        Text { x: 52; y: 128; text: windowCards.length + " open window" + (windowCards.length === 1 ? "" : "s"); color: t.ink; font.family: t.displayFace; font.pixelSize: 34; font.bold: true }
        Text { x: 54; y: 177; text: "Select an application from the shelf or a workspace above."; color: t.inkSoft; font.family: t.bodyFace; font.pixelSize: 14 }

        Row {
            x: 54; y: 244; spacing: 14
            Repeater {
                model: surface.windowCards.slice(0, 4)
                delegate: Item {
                    required property var modelData
                    width: surface.scenario === "overview"
                        ? Math.min(270, (surface.width - 150) / 4) : Math.min(228, (surface.width - 120) / 4)
                    height: surface.scenario === "overview" ? 186 : 142
                    Rectangle { anchors.fill: parent; color: modelData.focused ? Qt.rgba(0.18,0.12,0.16,0.96) : Qt.rgba(0.10,0.08,0.11,0.92); border.color: modelData.focused ? t.apricot : Qt.rgba(0.98,0.93,0.87,0.18); border.width: 1; radius: 4 }
                    Rectangle { x: 0; y: 0; width: parent.width * (modelData.focused ? 0.42 : 0.22); height: 3; color: modelData.focused ? t.apricot : t.mineral; radius: 1 }
                    Local.AppIcon { x: 20; y: 22; size: 42; iconName: modelData.icon; desktopId: modelData.label; fallback: "✦" }
                    Text { x: 20; y: 82; width: parent.width - 34; text: modelData.label; color: t.ink; font.family: t.bodyFace; font.pixelSize: 15; font.bold: true; elide: Text.ElideRight }
                    Text { x: 20; y: 110; width: parent.width - 34; text: modelData.detail; color: t.inkSoft; font.family: t.monoFace; font.pixelSize: 10; elide: Text.ElideRight; visible: surface.scenario === "overview" }
                    Text { x: 20; anchors.bottom: parent.bottom; anchors.bottomMargin: 18; text: "WS " + modelData.workspace + (modelData.floating ? "  ·  FLOAT" : ""); color: modelData.focused ? t.apricot : t.inkFaint; font.family: t.monoFace; font.pixelSize: 9 }
                    MouseArea { anchors.fill: parent; onClicked: surface.activateWindow(modelData.window); onEntered: surface.hoverLabel = "Return to " + modelData.label; onExited: surface.hoverLabel = "" }
                }
            }
        }
        Text { visible: windowCards.length === 0; x: 56; y: 264; text: "No mapped windows are available on this session."; color: t.inkSoft; font.family: t.bodyFace; font.pixelSize: 15 }
    }

    // Launcher: real searchable desktop entries, with a different scale and
    // material than the dock. The surface opens from the shelf, not as a
    // permanent dashboard.
    Rectangle {
        id: launcherPanel
        visible: surface.modalActive && surface.launcherOpen
        x: Math.max(36, (parent.width - 620) / 2); y: 92
        width: Math.min(620, parent.width - 72); height: Math.min(600, parent.height - 176)
        radius: 16; color: t.glassLight; border.color: Qt.rgba(0.16,0.10,0.12,0.24); border.width: 1
        z: 30

        Rectangle { x: 28; y: 0; width: 146; height: 3; color: t.apricot; radius: 1 }
        Text { x: 30; y: 28; text: "OPEN SOMETHING"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 10; font.letterSpacing: 1.8 }
        Text { x: 28; y: 58; text: "Index"; color: t.paperInk; font.family: t.displayFace; font.pixelSize: 42; font.bold: true }
        Text { x: 30; y: 106; text: "Applications, windows and actions"; color: t.paperSoft; font.family: t.bodyFace; font.pixelSize: 14 }

        Rectangle { x: 28; y: 143; width: parent.width - 56; height: 52; radius: 9; color: Qt.rgba(0.19,0.13,0.15,0.08); border.color: Qt.rgba(0.16,0.10,0.12,0.20); border.width: 1 }
        Text { x: 46; y: 155; width: 20; height: 30; text: "⌕"; color: t.apricot; font.pixelSize: 21; verticalAlignment: Text.AlignVCenter }
        Text { x: 78; y: 155; width: parent.width - 120; height: 30; text: "Search applications"; color: t.paperSoft; font.family: t.bodyFace; font.pixelSize: 16; verticalAlignment: Text.AlignVCenter; visible: launcherInput.text.length === 0 }
        TextInput {
            id: launcherInput
            x: 78; y: 155; width: parent.width - 120; height: 30
            color: t.paperInk; selectionColor: t.apricot; font.family: t.bodyFace; font.pixelSize: 16
            clip: true; focus: surface.launcherOpen
            onTextChanged: surface.query = text
            Keys.onEscapePressed: function(event) { surface.setScenario("empty"); event.accepted = true }
        }

        ListView {
            id: launcherResults
            x: 28; y: 222; width: parent.width - 56; height: Math.min(302, parent.height - 282)
            spacing: 4; clip: true; boundsBehavior: Flickable.StopAtBounds
            model: surface.filteredApps
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: launcherResults.width; height: 47; radius: 8
                color: index === 0 ? Qt.rgba(0.82,0.53,0.44,0.15) : "transparent"
                Local.AppIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 30; iconName: modelData.icon; desktopId: modelData.id; fallback: "✦"; foreground: t.paperInk }
                Text { x: 58; y: 11; text: modelData.name; color: t.paperInk; font.family: t.bodyFace; font.pixelSize: 14; font.bold: true }
                Text { x: 58; y: 31; width: parent.width - 82; text: modelData.genericName || modelData.comment || modelData.id; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 9; elide: Text.ElideRight }
                Text { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: index === 0 ? "ENTER" : ""; color: t.apricot; font.family: t.monoFace; font.pixelSize: 9 }
                MouseArea { anchors.fill: parent; onClicked: { surface.launch(modelData); surface.setScenario("empty") } }
            }
        }
        Text { visible: surface.filteredApps.length === 0; x: 30; y: 230; text: "No application matches this search."; color: t.paperSoft; font.family: t.bodyFace; font.pixelSize: 14 }
        Text { x: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: 22; text: "ESC  CLOSE"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 9; font.letterSpacing: 1.1 }
    }

    // MIX is a vertical sheet with a real PipeWire slider and real MPRIS
    // presence. It intentionally does not invent network/Bluetooth state.
    Rectangle {
        id: controlPanel
        visible: surface.modalActive && surface.controlsOpen
        x: parent.width - Math.min(460, parent.width * 0.34) - 26; y: 80
        width: Math.min(460, parent.width * 0.34); height: Math.min(590, parent.height - 150)
        radius: 16; color: t.glassLight; border.color: Qt.rgba(0.16,0.10,0.12,0.24); border.width: 1; z: 30
        Rectangle { x: 28; y: 0; width: 112; height: 3; color: t.mineral; radius: 1 }
        Text { x: 30; y: 28; text: "MIX"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 10; font.letterSpacing: 1.8 }
        Text { x: 28; y: 58; text: "Room controls"; color: t.paperInk; font.family: t.displayFace; font.pixelSize: 34; font.bold: true }
        Text { x: 30; y: 105; text: "Audio states respond to the real session."; color: t.paperSoft; font.family: t.bodyFace; font.pixelSize: 13 }

        Text { x: 30; y: 164; text: "OUTPUT"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 9; font.letterSpacing: 1.5 }
        Text { anchors.right: parent.right; anchors.rightMargin: 30; y: 158; text: surface.outputMuted ? "MUTED" : Math.round(surface.outputVolume * 100) + "%"; color: t.paperInk; font.family: t.monoFace; font.pixelSize: 18; font.bold: true }
        Rectangle { x: 30; y: 193; width: parent.width - 60; height: 7; radius: 3; color: Qt.rgba(0.16,0.10,0.12,0.14) }
        Rectangle { x: 30; y: 193; width: (parent.width - 60) * Math.min(1, Math.max(0, surface.outputVolume)); height: 7; radius: 3; color: t.apricot }
        MouseArea { x: 30; y: 176; width: parent.width - 60; height: 44; onClicked: surface.setVolume(Math.max(0, Math.min(1.5, mouse.x / width))) }

        Rectangle { x: 30; y: 240; width: parent.width - 60; height: 52; radius: 8; color: surface.outputMuted ? Qt.rgba(0.82,0.53,0.44,0.18) : Qt.rgba(0.16,0.10,0.12,0.07) }
        Text { x: 48; y: 240; width: parent.width - 112; height: 52; text: surface.outputMuted ? "Unmute output" : "Mute output"; color: t.paperInk; font.family: t.bodyFace; font.pixelSize: 14; font.bold: true; verticalAlignment: Text.AlignVCenter }
        Text { anchors.right: parent.right; anchors.rightMargin: 18; y: 240; width: 20; height: 52; text: "M"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 11; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter }
        MouseArea { x: 30; y: 240; width: parent.width - 60; height: 52; onClicked: surface.toggleMute() }

        Text { x: 30; y: 336; text: "PLAYER"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 9; font.letterSpacing: 1.5 }
        Text { x: 30; y: 364; width: parent.width - 60; text: activePlayer ? String(activePlayer.trackTitle || "Untitled") : "No MPRIS player active"; color: t.paperInk; font.family: t.bodyFace; font.pixelSize: 15; font.bold: true; elide: Text.ElideRight }
        Text { x: 30; y: 390; width: parent.width - 60; text: activePlayer ? String(activePlayer.trackArtist || "Unknown artist") : "Playback controls remain hidden until a player appears."; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 10; elide: Text.ElideRight }
        Text { anchors.right: parent.right; anchors.rightMargin: 30; y: 360; text: activePlayer && activePlayer.isPlaying ? "PLAYING" : "PAUSED"; color: t.mineral; font.family: t.monoFace; font.pixelSize: 9 }
        Rectangle { x: 30; y: 424; width: parent.width - 60; height: 1; color: t.ruleDark }
        Text { x: 30; y: 454; text: source && source.audio ? (source.audio.muted ? "Microphone muted" : "Microphone ready") : "Microphone unavailable"; color: t.paperSoft; font.family: t.bodyFace; font.pixelSize: 13 }
        Text { x: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: 24; text: "ESC  CLOSE"; color: t.paperSoft; font.family: t.monoFace; font.pixelSize: 9; font.letterSpacing: 1.1 }
    }

    // A small media sheet keeps the visual language distinct from MIX.
    Rectangle {
        id: mediaPanel
        visible: surface.modalActive && surface.mediaOpen
        x: Math.max(32, parent.width * 0.12); y: 92; width: Math.min(610, parent.width - 64); height: 320
        radius: 12; color: Qt.rgba(0.08,0.07,0.09,0.94); border.color: Qt.rgba(0.58,0.75,0.72,0.40); border.width: 1; z: 30
        Rectangle { x: 0; y: 0; width: 188; height: 3; color: t.mineral; radius: 1 }
        Text { x: 28; y: 26; text: "LISTENING"; color: t.inkSoft; font.family: t.monoFace; font.pixelSize: 10; font.letterSpacing: 1.8 }
        Text { x: 28; y: 64; width: 340; text: activePlayer ? String(activePlayer.trackTitle || "Untitled") : "No player active"; color: t.ink; font.family: t.displayFace; font.pixelSize: 30; font.bold: true; elide: Text.ElideRight }
        Text { x: 30; y: 112; width: 330; text: activePlayer ? String(activePlayer.trackArtist || "Unknown artist") + "  /  " + String(activePlayer.trackAlbum || ""): "Start a player to bring music into the room."; color: t.inkSoft; font.family: t.bodyFace; font.pixelSize: 14; elide: Text.ElideRight }
        Rectangle { x: 30; y: 162; width: 370; height: 4; radius: 2; color: Qt.rgba(1,1,1,0.15) }
        Rectangle { x: 30; y: 162; width: activePlayer && activePlayer.length > 0 ? 370 * Math.min(1, activePlayer.position / activePlayer.length) : 0; height: 4; radius: 2; color: t.apricot }
        Text { x: 30; y: 194; text: activePlayer ? formatLength(activePlayer.position) : "0:00"; color: t.inkFaint; font.family: t.monoFace; font.pixelSize: 10 }
        Text { x: 350; y: 194; text: activePlayer ? formatLength(activePlayer.length) : "0:00"; color: t.inkFaint; font.family: t.monoFace; font.pixelSize: 10 }
        Rectangle { x: 448; y: 64; width: 116; height: 116; radius: 58; color: t.plum; border.color: t.mineral; border.width: 1 }
        Text { anchors.centerIn: parent.children[5]; text: activePlayer && activePlayer.isPlaying ? "Ⅱ" : "▶"; color: t.ink; font.pixelSize: 28 }
        MouseArea { x: 438; y: 52; width: 136; height: 136; onClicked: surface.togglePlayback() }
        Text { x: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: 24; text: "ESC  CLOSE"; color: t.inkFaint; font.family: t.monoFace; font.pixelSize: 9 }
    }

    // Bottom shelf: the only persistent application surface. It adapts to
    // its actual model rather than reserving a fixed 112px band.
    Rectangle {
        id: dockShadow
        visible: surface.showDock
        x: (parent.width - dock.width) / 2 + 5; y: parent.height - 86 + 5
        width: dock.width; height: dock.height; radius: 19; color: "#09070B"; opacity: 0.46
    }
    Rectangle {
        id: dock
        visible: surface.showDock
        x: Math.max(22, (parent.width - width) / 2); y: parent.height - 92
        width: Math.min(parent.width - 44, Math.max(196, 30 + surface.dockGroups.length * 66 + 82)); height: 70
        radius: 18; color: t.glass; border.color: Qt.rgba(0.95,0.82,0.68,0.28); border.width: 1; z: 25
        Rectangle { x: 18; y: 0; width: 90; height: 3; color: t.apricot; radius: 1 }
        Row {
            x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Repeater {
                model: surface.dockGroups
                delegate: Item {
                    required property var modelData
                    width: t.dockIcon + 10; height: 60
                    property bool over: false
                    scale: over ? 1.08 : 1.0
                    Behavior on scale {
                        NumberAnimation {
                            duration: preferences.reducedMotion ? 0 : 160 * preferences.motionScale
                            easing.type: Easing.OutCubic
                        }
                    }
                    Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 12; color: over ? Qt.rgba(0.98,0.93,0.87,0.10) : "transparent" }
                    Local.AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 3; size: t.dockIcon - 6; iconName: modelData.icon; desktopId: modelData.id; fallback: "✦" }
                    Rectangle { visible: modelData.active; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; width: 18; height: 3; radius: 1; color: t.apricot }
                    Row { visible: modelData.windows.length > 1; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; spacing: 3; Repeater { model: Math.min(3, modelData.windows.length); delegate: Rectangle { required property int index; width: 4; height: 2; radius: 1; color: t.mineral } } }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: { parent.over = true; surface.hoverLabel = modelData.label } onExited: { parent.over = false; surface.hoverLabel = "" } onClicked: surface.activateGroup(modelData) }
                }
            }
            Rectangle { width: 1; height: 34; color: t.rule; anchors.verticalCenter: parent.verticalCenter }
            Item {
                width: 42; height: 60
                Text { anchors.centerIn: parent; text: "⌕"; color: t.ink; font.pixelSize: 24 }
                MouseArea { anchors.fill: parent; onClicked: surface.setScenario("launcher"); hoverEnabled: true; onEntered: surface.hoverLabel = "Search applications"; onExited: surface.hoverLabel = "" }
            }
            Item {
                width: 42; height: 60
                Text { anchors.centerIn: parent; text: "♫"; color: t.ink; font.pixelSize: 23 }
                MouseArea { anchors.fill: parent; onClicked: surface.setScenario("controls"); hoverEnabled: true; onEntered: surface.hoverLabel = "Audio and session"; onExited: surface.hoverLabel = "" }
            }
        }
    }

    Text {
        visible: surface.dockRole && surface.hoverLabel.length > 0
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: dock.top; anchors.bottomMargin: 8
        text: surface.hoverLabel; color: t.inkSoft; font.family: t.bodyFace; font.pixelSize: 12
        z: 40
    }

    // A quiet test legend. It is intentionally outside the production design
    // vocabulary and makes repeatable capture of real surface states simple.
    Row {
        visible: surface.showLegend && surface.modalActive
        x: 22; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; spacing: 8; z: 50
        Repeater {
            model: ["EMPTY", "APPS", "INDEX", "MIX", "LISTEN"]
            delegate: Rectangle {
                required property string modelData
                width: modelData === "INDEX" ? 62 : 54; height: 22; radius: 6
                color: Qt.rgba(0.05,0.04,0.06,0.62); border.color: Qt.rgba(0.95,0.82,0.68,0.20); border.width: 1
                Text { anchors.centerIn: parent; text: modelData; color: t.inkFaint; font.family: t.monoFace; font.pixelSize: 8; font.letterSpacing: 0.8 }
                MouseArea { anchors.fill: parent; onClicked: surface.setScenario(modelData === "EMPTY" ? "empty" : modelData === "APPS" ? "apps" : modelData === "INDEX" ? "launcher" : modelData === "MIX" ? "controls" : "media") }
            }
        }
    }
}
