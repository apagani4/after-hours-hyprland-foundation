import QtQuick
import Quickshell
import Quickshell.Io

// Read-only adapter for the existing schema-11 preferences model.
// The reconstruction consumes the same file but deliberately does not write
// to it yet: promotion requires an explicit UI Apply/Cancel path.
QtObject {
    id: root

    readonly property int schema: 11
    readonly property string sourcePath: {
        var overridePath = Quickshell.env("AFTER_HOURS_PREFERENCES")
        if (overridePath && overridePath.length > 0) return overridePath
        var configHome = Quickshell.env("XDG_CONFIG_HOME")
        var home = Quickshell.env("HOME")
        if (configHome && configHome.length > 0)
            return configHome + "/after-hours-hyprland/preferences.json"
        if (home && home.length > 0)
            return home + "/.config/after-hours-hyprland/preferences.json"
        return Quickshell.dataPath("preferences.json")
    }

    property bool ready: false
    property string status: "Loading preferences"
    property var state: defaults()

    readonly property var dockFavorites: state.desktop.dockFavorites
    readonly property string dockMode: state.desktop.dockMode
    readonly property bool dockEnabled: state.desktop.dockEnabled
    readonly property bool dockShowOpenWindows: state.desktop.dockShowOpenWindows
    readonly property string backgroundSet: state.background.set
    readonly property string backgroundLeft: state.hardware.backgroundLeft
    readonly property string backgroundRight: state.hardware.backgroundRight
    readonly property bool showClock: state.components.showClock
    readonly property bool showWorkspaces: state.components.showWorkspaces
    readonly property bool showMedia: state.components.showMedia
    readonly property bool reducedMotion: state.appearance.reducedMotion
    readonly property real motionScale: state.appearance.motionScale

    function defaults() {
        return {
            components: { showClock: true, showWorkspaces: true, showMedia: true },
            appearance: { reducedMotion: false, motionScale: 1.0 },
            background: { set: "pigment-room" },
            desktop: {
                dockEnabled: true,
                dockMode: "persistent",
                dockShowOpenWindows: true,
                dockFavorites: ["kitty", "dolphin", "firefox"]
            },
            hardware: { backgroundLeft: "", backgroundRight: "" }
        }
    }

    function isObject(value) {
        return value !== null && typeof value === "object" && !Array.isArray(value)
    }

    function stringsOr(value, fallback) {
        if (!Array.isArray(value)) return fallback.slice()
        var result = []
        for (var i = 0; i < value.length && result.length < 12; ++i) {
            if (typeof value[i] !== "string") continue
            var candidate = value[i].trim()
            if (candidate.length > 0 && candidate.length <= 96 && result.indexOf(candidate) < 0)
                result.push(candidate)
        }
        return result.length > 0 ? result : fallback.slice()
    }

    function oneOf(value, allowed, fallback) {
        var candidate = String(value || "")
        return allowed.indexOf(candidate) >= 0 ? candidate : fallback
    }

    function normalize(parsed) {
        var result = defaults()
        var desktop = isObject(parsed.desktop) ? parsed.desktop : {}
        var components = isObject(parsed.components) ? parsed.components : {}
        var appearance = isObject(parsed.appearance) ? parsed.appearance : {}
        var background = isObject(parsed.background) ? parsed.background : {}
        var hardware = isObject(parsed.hardware) ? parsed.hardware : {}
        result.components.showClock = typeof components.showClock === "boolean" ? components.showClock : true
        result.components.showWorkspaces = typeof components.showWorkspaces === "boolean" ? components.showWorkspaces : true
        result.components.showMedia = typeof components.showMedia === "boolean" ? components.showMedia : true
        result.appearance.reducedMotion = typeof appearance.reducedMotion === "boolean" ? appearance.reducedMotion : false
        var scale = Number(appearance.motionScale)
        result.appearance.motionScale = isFinite(scale) ? Math.max(0.5, Math.min(1.5, scale)) : 1.0
        result.background.set = oneOf(background.set, ["pigment-room", "nocturne-field", "nocturne-litho", "custom"], "pigment-room")
        var enabled = desktop.dockEnabled !== false
        var mode = oneOf(desktop.dockMode, ["persistent", "floating", "auto-hide", "smart", "disabled"], enabled ? "persistent" : "disabled")
        if (!enabled) mode = "disabled"
        result.desktop.dockEnabled = mode !== "disabled"
        result.desktop.dockMode = mode
        result.desktop.dockShowOpenWindows = desktop.dockShowOpenWindows !== false
        result.desktop.dockFavorites = stringsOr(desktop.dockFavorites, result.desktop.dockFavorites)
        result.hardware.backgroundLeft = typeof hardware.backgroundLeft === "string" ? hardware.backgroundLeft : ""
        result.hardware.backgroundRight = typeof hardware.backgroundRight === "string" ? hardware.backgroundRight : ""
        return result
    }

    function load(text) {
        try {
            var parsed = JSON.parse(text)
            if (!isObject(parsed)) throw new Error("not an object")
            state = normalize(parsed)
            status = "Loaded schema " + (parsed.schemaVersion || "legacy")
        } catch (error) {
            state = defaults()
            status = "Defaults used; preferences file was invalid"
        }
        ready = true
    }

    property var file: FileView {
        id: file
        path: root.sourcePath
        watchChanges: true
        printErrors: false
        onLoaded: root.load(text())
        onFileChanged: reload()
        onLoadFailed: {
            root.state = root.defaults()
            root.status = "Defaults used; preferences file was unavailable"
            root.ready = true
        }
    }
}
