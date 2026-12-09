import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "./" as Local

Scope {
    id: root

    property string study: "ledger"
    property bool launcherOpen: false
    property bool controlOpen: false
    property bool settingsOpen: false
    property bool atlasOpen: false
    property bool listeningOpen: false
    property bool everydayOpen: false
    property bool sessionOpen: false
    property bool helpOpen: false
    property string pendingSessionAction: ""
    property int studioPage: 0
    property int clockTick: 0
    property var preferences: Local.Preferences {}
    property var theme: Local.Theme { preferences: root.preferences }
    property var applications: DesktopEntries.applications.values
    property var audioSink: Pipewire.defaultAudioSink
    property var audioSource: Pipewire.defaultAudioSource
    property real audioVolume: audioSink && audioSink.audio ? audioSink.audio.volume : 0
    property real microphoneVolume: audioSource && audioSource.audio ? audioSource.audio.volume : 0
    property string audioLabel: audioSink && audioSink.audio
                              ? (audioSink.audio.muted ? "MUTED" : "VOL " + Math.round(audioSink.audio.volume * 100) + "%")
                              : "AUDIO —"
    property bool networkConnected: {
        var devices = Networking.devices.values
        for (var i = 0; i < devices.length; ++i) {
            if (devices[i].connected) return true
        }
        return false
    }
    property string networkLabel: networkConnected ? "ONLINE" : "OFFLINE"
    property string selectedPlayerBus: ""
    property var mediaPlayers: Mpris.players.values
    property var activePlayer: {
        var players = Mpris.players.values
        for (var i = 0; i < players.length; ++i) {
            if (players[i].isPlaying) return players[i]
        }
        return players.length > 0 ? players[0] : null
    }
    property var mediaPlayer: {
        var players = Mpris.players.values
        if (selectedPlayerBus.length > 0) {
            for (var i = 0; i < players.length; ++i) {
                if (players[i].dbusName === selectedPlayerBus) return players[i]
            }
        }
        for (var j = 0; j < players.length; ++j) {
            if (players[j].isPlaying) return players[j]
        }
        return players.length > 0 ? players[0] : null
    }
    // PwNodePeakMonitor creates an internal PipeWire monitor node while it is
    // active. Enumerating untracked stream objects here caused a binding loop
    // on Quickshell 0.3.2 and Qt 6.12.1. Per-application routing remains in
    // pavucontrol until a stable tracked-node API is available.
    property var audioStreams: []
    property bool audioAnalysisActive: preferences.audioAnalysisEnabled
        && preferences.visualizerEnabled
        && preferences.listeningRoom
        && (listeningOpen || controlOpen)
    property real audioPeak: 0
    property bool osdVisible: false
    property bool osdArmed: false
    property string osdKind: "output"
    property string osdTitle: "OUTPUT"
    property string osdDetail: "VOLUME"
    property real osdValue: 0
    property string osdDisplayValue: "0%"
    property int notificationCount: 0
    property bool doNotDisturb: false
    property string clipboardPreview: ""
    property bool clipboardPreviewAvailable: false
    property int sessionInhibitorCount: 0
    readonly property string captureScript: Quickshell.env("AFTER_HOURS_CAPTURE_SCRIPT") || "after-hours-capture"
    readonly property string clipboardScript: Quickshell.env("AFTER_HOURS_CLIPBOARD_SCRIPT") || "after-hours-clipboard"
    property string focusedWorkspaceLabel: Hyprland.focusedWorkspace
        ? "workspace " + Hyprland.focusedWorkspace.id : "workspace —"
    property string activeMonitorName: Hyprland.focusedMonitor
        ? Hyprland.focusedMonitor.name : ""
    property bool fullscreenActive: Hyprland.focusedWorkspace
        ? !!Hyprland.focusedWorkspace.hasFullscreen : false

    function toggleLauncher() {
        launcherOpen = !launcherOpen
        if (launcherOpen) {
            controlOpen = false
            settingsOpen = false
            atlasOpen = false
            listeningOpen = false
            everydayOpen = false
            sessionOpen = false
            helpOpen = false
        }
    }

    function toggleControl() {
        controlOpen = !controlOpen
        if (controlOpen) {
            launcherOpen = false
            settingsOpen = false
            atlasOpen = false
            listeningOpen = false
            everydayOpen = false
            sessionOpen = false
            helpOpen = false
        }
    }

    function toggleListeningRoom() {
        if (!preferences.listeningRoom) {
            listeningOpen = false
            return
        }
        listeningOpen = !listeningOpen
        if (listeningOpen) {
            launcherOpen = false
            controlOpen = false
            settingsOpen = false
            atlasOpen = false
            everydayOpen = false
            sessionOpen = false
            helpOpen = false
        }
    }

    function toggleEveryday() {
        everydayOpen = !everydayOpen
        if (everydayOpen) {
            launcherOpen = false
            controlOpen = false
            settingsOpen = false
            atlasOpen = false
            listeningOpen = false
            sessionOpen = false
            helpOpen = false
            refreshClipboardPreview()
        }
    }

    function toggleStudio() {
        settingsOpen = !settingsOpen
        if (settingsOpen) {
            launcherOpen = false
            controlOpen = false
            atlasOpen = false
            listeningOpen = false
            everydayOpen = false
            sessionOpen = false
            helpOpen = false
        }
    }

    function openStudioPage(index) {
        studioPage = Math.max(0, Math.min(3, index))
        if (!settingsOpen) {
            settingsOpen = true
            launcherOpen = false
            controlOpen = false
            atlasOpen = false
            listeningOpen = false
            everydayOpen = false
            sessionOpen = false
            helpOpen = false
        }
    }

    function toggleHelp() {
        helpOpen = !helpOpen
        if (helpOpen) {
            launcherOpen = false
            controlOpen = false
            settingsOpen = false
            atlasOpen = false
            listeningOpen = false
            everydayOpen = false
            sessionOpen = false
        }
    }

    function toggleAtlas() {
        atlasOpen = !atlasOpen
        if (atlasOpen) {
            launcherOpen = false
            controlOpen = false
            settingsOpen = false
            listeningOpen = false
            everydayOpen = false
            sessionOpen = false
            helpOpen = false
        }
    }

    function closeOverlays() {
        launcherOpen = false
        controlOpen = false
        settingsOpen = false
        atlasOpen = false
        listeningOpen = false
        everydayOpen = false
        sessionOpen = false
        helpOpen = false
        pendingSessionAction = ""
    }

    function toggleSession() {
        sessionOpen = !sessionOpen
        pendingSessionAction = ""
        if (sessionOpen) {
            launcherOpen = false
            controlOpen = false
            settingsOpen = false
            atlasOpen = false
            listeningOpen = false
            everydayOpen = false
            helpOpen = false
            refreshSessionInhibitors()
        }
    }

    function requestSessionAction(action) {
        if (action === "lock") {
            lockSession()
            return
        }
        if (pendingSessionAction !== action) {
            pendingSessionAction = action
            return
        }
        pendingSessionAction = ""
        closeOverlays()
        if (action === "suspend") Quickshell.execDetached(["systemctl", "suspend"])
        else if (action === "logout") Quickshell.execDetached(["uwsm", "stop"])
        else if (action === "reboot") Quickshell.execDetached(["systemctl", "reboot"])
        else if (action === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"])
    }

    function refreshSessionInhibitors() {
        if (sessionInhibitorProbe.running) return
        sessionInhibitorCount = 0
        sessionInhibitorProbe.running = true
    }

    function selectMediaPlayer(player) {
        if (player && player.dbusName) selectedPlayerBus = player.dbusName
    }

    function toggleMedia(player) {
        if (player && player.canTogglePlaying) player.togglePlaying()
    }

    function previousMedia(player) {
        if (player && player.canGoPrevious) player.previous()
    }

    function nextMedia(player) {
        if (player && player.canGoNext) player.next()
    }

    function seekMedia(player, position) {
        if (!player || !player.canSeek || !player.positionSupported) return
        player.position = Math.max(0, Math.min(player.length, position))
        player.positionChanged()
    }

    function dispatchWorkspace(id) {
        // Hyprland 0.57.2 with Lua config expects this expression form.
        workspaceDispatch.command = ["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"]
        workspaceDispatch.running = true
    }

    function openTerminal() {
        Quickshell.execDetached(["kitty"])
        closeOverlays()
    }

    function openFileManager() {
        Quickshell.execDetached(["dolphin"])
        closeOverlays()
    }

    function cycleWindow() {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.cycle_next({ next = true })")
        else
            Hyprland.dispatch("cyclenext")
        closeOverlays()
    }

    function toggleFullscreen() {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.fullscreen({ action = \"toggle\" })")
        else
            Hyprland.dispatch("fullscreen")
        closeOverlays()
    }

    function closeFocusedWindow() {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.close()")
        else
            Hyprland.dispatch("closewindow")
        closeOverlays()
    }

    function validWindowAddress(toplevel) {
        var address = String(toplevel && toplevel.address || "")
        return /^0x[0-9a-fA-F]+$/.test(address) ? address : ""
    }

    function windowStillExists(address) {
        if (!/^0x[0-9a-fA-F]+$/.test(address)) return false
        var workspaces = Hyprland.workspaces.values
        for (var w = 0; w < workspaces.length; ++w) {
            var windows = workspaces[w].toplevels ? workspaces[w].toplevels.values : []
            for (var i = 0; i < windows.length; ++i) {
                if (String(windows[i].address || "") === address) return true
            }
        }
        return false
    }

    function activateWindow(toplevel) {
        var address = validWindowAddress(toplevel)
        if (!address || !windowStillExists(address)) return false
        if (toplevel.activate) toplevel.activate()
        else if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + address + "\" })")
        return true
    }

    function closeWindow(toplevel) {
        var address = validWindowAddress(toplevel)
        if (!address || !windowStillExists(address)) return false
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.close({ window = \"address:" + address + "\" })")
        else
            Hyprland.dispatch("closewindow address:" + address)
        return true
    }

    function toggleWindowFloating(toplevel) {
        var address = validWindowAddress(toplevel)
        if (!address || !windowStillExists(address)) return false
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.float({ window = \"address:" + address + "\" })")
        else {
            Hyprland.dispatch("focuswindow address:" + address)
            Hyprland.dispatch("togglefloating")
        }
        return true
    }

    function toggleWindowFullscreen(toplevel) {
        var address = validWindowAddress(toplevel)
        if (!address || !windowStillExists(address)) return false
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.fullscreen({ window = \"address:" + address + "\", action = \"toggle\" })")
        else {
            Hyprland.dispatch("focuswindow address:" + address)
            Hyprland.dispatch("fullscreen")
        }
        return true
    }

    function moveWindowToMonitor(toplevel, monitorName) {
        var address = validWindowAddress(toplevel)
        var target = String(monitorName || "")
        if (!address || !windowStillExists(address) || target.length === 0) return false
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.window.move({ window = \"address:" + address
                              + "\", monitor = \"" + target.replace(/\"/g, "")
                              + "\", follow = true })")
        else {
            Hyprland.dispatch("focuswindow address:" + address)
            Hyprland.dispatch("movewindow mon:" + target)
        }
        return true
    }

    function moveWindowToWorkspace(toplevel, workspaceId) {
        if (!toplevel || !workspaceId || workspaceId < 1) return false
        var address = String(toplevel.address || "")
        if (!/^0x[0-9a-fA-F]+$/.test(address)) return false

        // Verify the object still exists before dispatching. Atlas can remain
        // open while an application closes or changes workspace.
        var exists = false
        var workspaces = Hyprland.workspaces.values
        for (var w = 0; w < workspaces.length && !exists; ++w) {
            var windows = workspaces[w].toplevels ? workspaces[w].toplevels.values : []
            for (var i = 0; i < windows.length; ++i) {
                var candidate = String(windows[i].address || "")
                if (!candidate.length && windows[i].lastIpcObject)
                    candidate = String(windows[i].lastIpcObject.address || "")
                if (candidate === address) {
                    exists = true
                    break
                }
            }
        }
        if (!exists) return false

        var selector = "address:" + address
        if (Hyprland.usingLua) {
            Hyprland.dispatch("hl.dsp.window.move({ window = \"" + selector
                              + "\", workspace = " + workspaceId + ", follow = false })")
        } else {
            Hyprland.dispatch("movetoworkspacesilent " + workspaceId + "," + selector)
        }
        Hyprland.refreshToplevels()
        return true
    }

    function setAudioVolume(value) {
        if (audioSink && audioSink.audio) audioSink.audio.volume = value
    }

    function toggleAudioMute() {
        if (audioSink && audioSink.audio) audioSink.audio.muted = !audioSink.audio.muted
    }

    function toggleMicrophoneMute() {
        if (audioSource && audioSource.audio) audioSource.audio.muted = !audioSource.audio.muted
    }

    function lockSession() {
        Quickshell.execDetached(["loginctl", "lock-session"])
        closeOverlays()
    }

    function openNotifications() {
        Quickshell.execDetached(["swaync-client", "-t"])
        closeOverlays()
    }

    function toggleDoNotDisturb() {
        Quickshell.execDetached(["swaync-client", "-d"])
    }

    function runCapture(mode) {
        if (!captureScript || captureScript.length === 0) return
        if (mode === "ocr" && !preferences.captureOcrEnabled) return
        Quickshell.execDetached([captureScript, mode])
        closeOverlays()
    }

    function refreshClipboardPreview() {
        if (!everydayOpen || clipboardPreviewProcess.running) return
        clipboardPreviewProcess.running = true
    }

    function showOsd(kind, title, detail, value, displayValue) {
        if (!preferences.osdEnabled || !osdArmed || fullscreenActive) return
        osdKind = kind
        osdTitle = title
        osdDetail = detail
        osdValue = Math.max(0, Math.min(1, Number(value) || 0))
        osdDisplayValue = displayValue || Math.round(osdValue * 100) + "%"
        osdVisible = true
        osdHide.restart()
    }

    function showOutputOsd() {
        if (!audioSink || !audioSink.audio) return
        var muted = audioSink.audio.muted
        var value = Math.max(0, Math.min(1, audioVolume))
        showOsd("output", "OUTPUT", muted ? "MUTED" : "VOLUME", value, muted ? "—" : Math.round(value * 100) + "%")
    }

    function showMicrophoneOsd() {
        if (!audioSource || !audioSource.audio) return
        var muted = audioSource.audio.muted
        var value = Math.max(0, Math.min(1, microphoneVolume))
        showOsd("microphone", "MICROPHONE", muted ? "MUTED" : "INPUT", value, muted ? "—" : Math.round(value * 100) + "%")
    }

    function openAudioMixer() {
        Quickshell.execDetached(["pavucontrol"])
        closeOverlays()
    }

    function applyBackgrounds() {
        var script = Quickshell.env("AFTER_HOURS_BACKGROUND_SCRIPT")
        if (script && script.length > 0)
            Quickshell.execDetached([script, "start"])
    }

    Process {
        id: workspaceDispatch
        running: false
        command: ["true"]
    }

    // One shared clock pulse keeps all monitor bars synchronized without a
    // separate timer per output.
    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.clockTick += 1
    }

    Timer {
        id: osdArm
        interval: 1400
        running: true
        repeat: false
        onTriggered: root.osdArmed = true
    }

    Timer {
        id: osdHide
        interval: root.preferences.reducedMotion ? 900 : 1350
        repeat: false
        onTriggered: root.osdVisible = false
    }

    Connections {
        target: root.audioSink && root.audioSink.audio ? root.audioSink.audio : null
        function onVolumesChanged() { root.showOutputOsd() }
        function onMutedChanged() { root.showOutputOsd() }
    }

    Connections {
        target: root.audioSource && root.audioSource.audio ? root.audioSource.audio : null
        function onVolumesChanged() { root.showMicrophoneOsd() }
        function onMutedChanged() { root.showMicrophoneOsd() }
    }

    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() { root.showOutputOsd() }
        function onDefaultAudioSourceChanged() { root.showMicrophoneOsd() }
    }

    Process {
        id: notificationFeed
        command: ["swaync-client", "--subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) {
                var parsed
                try { parsed = JSON.parse(line) } catch (error) { return }
                var nextCount = Number(parsed.count || 0)
                if (root.osdArmed && nextCount > root.notificationCount)
                    root.showOsd("attention", "ATTENTION", "NEW NOTIFICATION", Math.min(1, nextCount / 9), String(nextCount))
                root.notificationCount = nextCount
                root.doNotDisturb = !!parsed.dnd
            }
        }
    }

    Process {
        id: clipboardPreviewProcess
        command: ["wl-paste", "--no-newline"]
        running: false
        stdout: StdioCollector { id: clipboardCollector }
        onExited: function(exitCode) {
            root.clipboardPreviewAvailable = exitCode === 0
            root.clipboardPreview = exitCode === 0 ? clipboardCollector.text : ""
        }
    }

    Process {
        id: sessionInhibitorProbe
        command: ["systemd-inhibit", "--list", "--no-legend"]
        running: false
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) {
                // Only retain an aggregate count. Inhibitor names and command
                // lines can contain private application or document data.
                if (line.trim().length > 0) root.sessionInhibitorCount += 1
            }
        }
    }

    PwObjectTracker {
        objects: {
            var tracked = []
            if (root.audioSink) tracked.push(root.audioSink)
            if (root.audioSource) tracked.push(root.audioSource)
            return tracked
        }
    }

    PwNodePeakMonitor {
        id: peakMonitor
        node: root.audioSink
        enabled: root.audioAnalysisActive
        Component.onCompleted: root.audioPeak = peak
        onPeakChanged: root.audioPeak = peak
    }

    // DesktopEntries is populated asynchronously on some 0.3.x builds. Keep
    // the launcher reactive to the documented signal and perform one startup
    // refresh only; this avoids a permanent polling loop.
    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            root.applications = DesktopEntries.applications.values
        }
    }

    Timer {
        interval: 800
        running: true
        repeat: false
        onTriggered: root.applications = DesktopEntries.applications.values
    }

    IpcHandler {
        target: "after-hours"
        function toggleLauncher(): void { root.toggleLauncher() }
        function toggleControl(): void { root.toggleControl() }
        function toggleListeningRoom(): void { root.toggleListeningRoom() }
        function toggleEveryday(): void { root.toggleEveryday() }
        function toggleSession(): void { root.toggleSession() }
        function toggleHelp(): void { root.toggleHelp() }
        function toggleStudio(): void { root.toggleStudio() }
        function studioPage(index: int): void { root.openStudioPage(index) }
        function toggleAtlas(): void { root.toggleAtlas() }
        function closeOverlays(): void { root.closeOverlays() }
        function exportProfile(path: string): void { root.preferences.exportProfile(path) }
        function importProfile(path: string): void { root.preferences.importProfile(path) }
        function resetPreferences(): void { root.preferences.resetDefaults() }
        function focusWorkspace(id: int): void { root.dispatchWorkspace(id) }
        function activateWindow(address: string): void {
            if (!/^0x[0-9a-fA-F]+$/.test(address)) return
            var windows = Hyprland.workspaces.values
            for (var w = 0; w < windows.length; ++w) {
                var values = windows[w].toplevels ? windows[w].toplevels.values : []
                for (var i = 0; i < values.length; ++i) {
                    if (String(values[i].address || "") === address) {
                        root.activateWindow(values[i])
                        return
                    }
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            color: "transparent"
            anchors {
                top: root.study !== "corner" && root.preferences.barPosition === "top"
                left: root.study !== "rail"
                right: root.study !== "rail"
                bottom: root.study === "rail" || root.study === "corner"
                        || (root.study !== "corner" && root.preferences.barPosition === "bottom")
            }
            margins {
                top: 0
                left: root.study === "rail" ? 10 : 0
                right: root.study === "rail" ? 0 : 0
                bottom: root.study === "corner" ? 16 : 0
            }
            implicitWidth: root.study === "rail" ? root.theme.railWidth
                           : root.study === "corner" ? 360 : 1000
            implicitHeight: root.study === "rail" ? 1000
                            : root.study === "corner" ? 86 : root.theme.barHeight
            exclusiveZone: root.study === "rail" ? root.theme.railWidth + 10
                          : root.study === "corner" ? 102 : root.theme.barHeight + 10

            Local.StudyBar {
                anchors.fill: parent
                visible: root.study !== "field"
                shell: root
                theme: root.theme
                monitor: Hyprland.monitorFor(modelData)
                study: root.study
            }

            Local.FieldBar {
                anchors.fill: parent
                visible: root.study === "field"
                shell: root
                theme: root.theme
                monitor: Hyprland.monitorFor(modelData)
            }
        }
    }

    // A per-monitor application shelf. The panel is tall enough to contain a
    // context menu that unfolds upward, but reserves only the shelf's bottom
    // strip. The transparent remainder has no input region, so applications
    // retain their normal pointer surface everywhere else.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: applicationDeckWindow
            required property var modelData
            screen: modelData
            visible: root.preferences.dockEnabled && root.preferences.dockMode !== "disabled" && !deck.monitorFullscreen
            color: "transparent"
            aboveWindows: true
            implicitHeight: 520
            // Only persistent mode reserves space. Other modes deliberately
            // float or reveal at the edge, so opening a window does not
            // unpredictably re-tile the desktop. The reservation derives from
            // the actual shelf height rather than a second magic dimension.
            exclusiveZone: deck.shelfVisible && deck.dockMode === "persistent" && deck.shelfItem
                ? Math.ceil(deck.shelfItem.height + 24) : 0
            focusable: deck.contextOpen
            // Keep the full-screen compositor layer visually available but
            // restrict its Wayland input region to the shelf and its menu.
            // Applications therefore remain clickable everywhere else.
            mask: Region {
                Region { item: deck.shelfVisible ? deck.shelfItem : deck.edgeItem }
                Region {
                    x: deck.contextOpen ? deck.contextItem.x : 0
                    y: deck.contextOpen ? deck.contextItem.y : 0
                    width: deck.contextOpen ? deck.contextItem.width : 0
                    height: deck.contextOpen ? deck.contextItem.height : 0
                }
            }
            WlrLayershell.layer: WlrLayer.Top
            anchors { left: true; right: true; bottom: true }

            Local.ApplicationDeck {
                id: deck
                anchors.fill: parent
                shell: root
                theme: root.theme
                monitor: Hyprland.monitorFor(modelData)
            }
        }
    }

    // The contextual field lives below normal windows and never reserves
    // space. It is created once per screen, but its contents stay inert unless
    // that monitor's active workspace is genuinely empty.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.preferences.contextualDesk
            color: "transparent"
            aboveWindows: false
            exclusiveZone: 0
            focusable: false
            WlrLayershell.layer: WlrLayer.Bottom
            anchors { top: true; left: true; right: true; bottom: true }

            Local.LivingField {
                anchors.fill: parent
                visible: !root.preferences.canvasEnabled
                shell: root
                theme: root.theme
                monitor: Hyprland.monitorFor(modelData)
            }

            Local.LivingCanvas {
                anchors.fill: parent
                visible: root.preferences.canvasEnabled
                shell: root
                theme: root.theme
                monitor: Hyprland.monitorFor(modelData)
            }
        }
    }

    Component {
        id: overlayComponent
        Local.StudyOverlay {
            shell: root
            theme: root.theme
            applications: root.applications
            study: root.study
        }
    }

    Component {
        id: fieldOverlayComponent
        Local.FieldOverlay {
            shell: root
            theme: root.theme
            applications: root.applications
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: (root.launcherOpen || root.controlOpen || root.settingsOpen || root.atlasOpen || root.listeningOpen || root.everydayOpen || root.sessionOpen || root.helpOpen)
                     && (!root.activeMonitorName || modelData.name === root.activeMonitorName)
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            focusable: true

            Loader {
                anchors.fill: parent
                // Session surfaces are interactive and short-lived. Avoid
                // asynchronous incubation when the user changes surfaces
                // quickly; deterministic teardown is more important here
                // than hiding a few milliseconds of construction time.
                asynchronous: false
                active: root.launcherOpen || root.controlOpen || root.settingsOpen || root.atlasOpen || root.listeningOpen || root.everydayOpen || root.sessionOpen || root.helpOpen
                sourceComponent: !(root.launcherOpen || root.controlOpen || root.settingsOpen || root.atlasOpen || root.listeningOpen || root.everydayOpen || root.sessionOpen || root.helpOpen) ? null
                                 : root.sessionOpen ? sessionComponent
                                 : root.settingsOpen ? studioComponent
                                 : root.listeningOpen ? listeningComponent
                                 : root.atlasOpen ? atlasComponent
                                 : root.everydayOpen ? everydayComponent
                                 : root.helpOpen ? helpComponent
                                 : root.study === "field" ? fieldOverlayComponent : overlayComponent
            }
        }

    }

    Component {
        id: studioComponent
        Local.PersonalizationStudio {
            shell: root
            theme: root.theme
            preferences: root.preferences
            page: root.studioPage
        }
    }

    Component {
        id: listeningComponent
        Local.ListeningRoom {
            shell: root
            theme: root.theme
        }
    }

    Component {
        id: atlasComponent
        Local.WindowAtlas {
            shell: root
            theme: root.theme
        }
    }

    Component {
        id: everydayComponent
        Local.EverydayDeck {
            shell: root
            theme: root.theme
        }
    }

    Component {
        id: sessionComponent
        Local.SessionDeck {
            shell: root
            theme: root.theme
        }
    }

    Component {
        id: helpComponent
        Local.CommandField {
            shell: root
            theme: root.theme
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.osdVisible && !root.fullscreenActive
                     && (!root.activeMonitorName || modelData.name === root.activeMonitorName)
            color: "transparent"
            aboveWindows: true
            exclusiveZone: 0
            focusable: false
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; left: true; right: true; bottom: true }

            Local.AHInstrumentOsd {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 112
                shell: root
                theme: root.theme
            }
        }
    }
}
