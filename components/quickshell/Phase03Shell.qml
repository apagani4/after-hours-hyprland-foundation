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
    property string focusedWorkspaceLabel: Hyprland.focusedWorkspace
        ? "workspace " + Hyprland.focusedWorkspace.id : "workspace —"
    property string activeMonitorName: Hyprland.focusedMonitor
        ? Hyprland.focusedMonitor.name : ""

    function toggleLauncher() {
        launcherOpen = !launcherOpen
        if (launcherOpen) {
            controlOpen = false
            settingsOpen = false
            atlasOpen = false
            listeningOpen = false
        }
    }

    function toggleControl() {
        controlOpen = !controlOpen
        if (controlOpen) {
            launcherOpen = false
            settingsOpen = false
            atlasOpen = false
            listeningOpen = false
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
        }
    }

    function toggleStudio() {
        settingsOpen = !settingsOpen
        if (settingsOpen) {
            launcherOpen = false
            controlOpen = false
            atlasOpen = false
            listeningOpen = false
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
        }
    }

    function toggleAtlas() {
        atlasOpen = !atlasOpen
        if (atlasOpen) {
            launcherOpen = false
            controlOpen = false
            settingsOpen = false
            listeningOpen = false
        }
    }

    function closeOverlays() {
        launcherOpen = false
        controlOpen = false
        settingsOpen = false
        atlasOpen = false
        listeningOpen = false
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
        function toggleStudio(): void { root.toggleStudio() }
        function studioPage(index: int): void { root.openStudioPage(index) }
        function toggleAtlas(): void { root.toggleAtlas() }
        function closeOverlays(): void { root.closeOverlays() }
        function exportProfile(path: string): void { root.preferences.exportProfile(path) }
        function importProfile(path: string): void { root.preferences.importProfile(path) }
        function resetPreferences(): void { root.preferences.resetDefaults() }
        function focusWorkspace(id: int): void { root.dispatchWorkspace(id) }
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
            visible: (root.launcherOpen || root.controlOpen || root.settingsOpen || root.atlasOpen || root.listeningOpen)
                     && (!root.activeMonitorName || modelData.name === root.activeMonitorName)
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            focusable: true

            Loader {
                anchors.fill: parent
            active: root.launcherOpen || root.controlOpen || root.settingsOpen || root.atlasOpen || root.listeningOpen
            sourceComponent: root.settingsOpen ? studioComponent
                             : root.listeningOpen ? listeningComponent
                             : root.atlasOpen ? atlasComponent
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
}
