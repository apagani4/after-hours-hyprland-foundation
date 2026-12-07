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

    property bool launcherOpen: false
    property bool controlOpen: false
    property string focusedWorkspaceLabel: Hyprland.focusedWorkspace ? "workspace " + Hyprland.focusedWorkspace.id : "workspace —"
    property var activePlayer: {
        var players = Mpris.players.values
        for (var i = 0; i < players.length; ++i) {
            if (players[i].isPlaying) return players[i]
        }
        return players.length > 0 ? players[0] : null
    }
    property var audioSink: Pipewire.defaultAudioSink
    property real audioVolume: audioSink && audioSink.audio ? audioSink.audio.volume : 0
    property string audioLabel: audioSink && audioSink.audio
                              ? (audioSink.audio.muted ? "MUTED" : "VOL " + Math.round(audioSink.audio.volume * 100) + "%")
                              : "AUDIO —"
    property string networkLabel: {
        var devices = Networking.devices.values
        for (var i = 0; i < devices.length; ++i) {
            if (devices[i].connected) return devices[i].name || "connected"
        }
        return "offline"
    }
    property var theme: Local.Theme {}
    property var applications: DesktopEntries.applications.values

    function toggleLauncher() {
        launcherOpen = !launcherOpen
        if (launcherOpen) controlOpen = false
    }

    function toggleControl() {
        controlOpen = !controlOpen
        if (controlOpen) launcherOpen = false
    }

    function closeOverlays() {
        launcherOpen = false
        controlOpen = false
    }

    function dispatchWorkspace(id) {
        // Hyprland 0.57.2 with Lua config expects an hl.dsp expression.
        workspaceDispatch.command = ["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"]
        workspaceDispatch.running = true
    }

    function setAudioVolume(value) {
        if (audioSink && audioSink.audio) audioSink.audio.volume = value
    }

    function openNotifications() {
        Quickshell.execDetached(["swaync-client", "-t"])
        closeOverlays()
    }

    function openAudioMixer() {
        Quickshell.execDetached(["pavucontrol"])
        closeOverlays()
    }

    Process {
        id: workspaceDispatch
        running: false
        command: ["true"]
    }

    // PwNode.audio is reactive and writable only while the node is tracked.
    PwObjectTracker {
        objects: root.audioSink ? [root.audioSink] : []
    }

    IpcHandler {
        target: "after-hours"
        function toggleLauncher(): void { root.toggleLauncher() }
        function toggleControl(): void { root.toggleControl() }
        function closeOverlays(): void { root.closeOverlays() }
        function focusWorkspace(id: int): void { root.dispatchWorkspace(id) }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWindow
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            margins { top: 10; left: 10; right: 10 }
            implicitHeight: root.theme.barHeight
            exclusiveZone: root.theme.barHeight + 10
            color: "transparent"

            Local.Bar {
                anchors.fill: parent
                shell: root
                theme: root.theme
                monitor: Hyprland.monitorFor(modelData)
            }
        }

    }

    Component {
        id: overlayComponent
        Local.Overlay {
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
            visible: root.launcherOpen || root.controlOpen
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            focusable: true

            Loader {
                anchors.fill: parent
                active: root.launcherOpen || root.controlOpen
                sourceComponent: overlayComponent
            }
        }
    }
}
