import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: preferences

    readonly property int currentSchema: 11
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
    readonly property string assetRoot: {
        var overridePath = Quickshell.env("AFTER_HOURS_ASSET_ROOT")
        return overridePath && overridePath.length > 0
            ? overridePath
            : Qt.resolvedUrl("../../assets/backgrounds")
    }

    property bool ready: false
    property bool saving: false
    property string status: "Loading preferences"
    property var state: defaultState()

    readonly property int barHeight: state.appearance.barHeight
    readonly property int barInsetTop: state.appearance.barInsetTop
    readonly property string density: state.appearance.density
    readonly property string palette: state.appearance.palette
    readonly property string accentName: state.appearance.accent
    readonly property real surfaceOpacity: state.appearance.surfaceOpacity
    readonly property bool motion: state.appearance.motion
    readonly property real motionScale: state.appearance.motionScale
    readonly property bool reducedMotion: state.appearance.reducedMotion
    readonly property string barPosition: state.appearance.barPosition
    readonly property string backgroundSet: state.background.set
    readonly property string backgroundLeft: state.hardware.backgroundLeft
    readonly property string backgroundRight: state.hardware.backgroundRight
    readonly property bool showMedia: state.components.showMedia
    readonly property bool showNetwork: state.components.showNetwork
    readonly property bool showClock: state.components.showClock
    readonly property bool showWorkspaces: state.components.showWorkspaces
    readonly property bool contextualDesk: state.desktop.contextualDesk
    readonly property bool contextualMedia: state.desktop.contextualMedia
    readonly property bool canvasEnabled: state.desktop.canvasEnabled
    readonly property string canvasLayout: state.desktop.canvasLayout
    readonly property bool dockEnabled: state.desktop.dockEnabled
    readonly property string dockMode: state.desktop.dockMode
    readonly property bool dockAutoHide: state.desktop.dockAutoHide
    readonly property bool dockShowOpenWindows: state.desktop.dockShowOpenWindows
    readonly property var dockFavorites: state.desktop.dockFavorites
    readonly property bool atlasPreviews: state.atlas.previews
    readonly property bool listeningRoom: state.media.listeningRoom
    readonly property bool visualizerEnabled: state.media.visualizer
    readonly property bool audioAnalysisEnabled: state.media.audioAnalysis
    readonly property bool colorResponseEnabled: state.media.colorResponse
    readonly property string visualizerStyle: state.media.visualizerStyle
    readonly property bool osdEnabled: state.tools.osd
    readonly property bool clipboardHistoryEnabled: state.tools.clipboardHistory
    readonly property bool captureOcrEnabled: state.tools.captureOcr
    readonly property bool lockOnIdleEnabled: state.session.lockOnIdle
    readonly property int idleLockSeconds: state.session.idleLockSeconds
    readonly property bool screenOffOnIdleEnabled: state.session.screenOffOnIdle
    readonly property int screenOffSeconds: state.session.screenOffSeconds
    readonly property bool lockBeforeSuspendEnabled: state.session.lockBeforeSuspend
    readonly property string applicationTheme: state.integration.applicationTheme

    property bool ignoreFileChanges: false
    property bool importing: false
    property bool pendingRecovery: false

    function defaultState() {
        return {
            schemaVersion: preferences.currentSchema,
            appearance: {
                palette: "after-hours",
                accent: "coral",
                surfaceOpacity: 0.92,
                density: "compact",
                barHeight: 64,
                barInsetTop: 6,
                barPosition: "top",
                motion: true,
                motionScale: 1.0,
                reducedMotion: false
            },
            background: {
                set: "pigment-room"
            },
            components: {
                showMedia: true,
                showNetwork: true,
                showClock: true,
                showWorkspaces: true
            },
            desktop: {
                contextualDesk: false,
                contextualMedia: true,
                canvasEnabled: false,
                canvasLayout: "editorial",
                dockEnabled: true,
                dockMode: "persistent",
                dockAutoHide: false,
                dockShowOpenWindows: true,
                dockFavorites: ["kitty", "dolphin", "firefox"]
            },
            atlas: {
                previews: false
            },
            media: {
                listeningRoom: true,
                visualizer: true,
                audioAnalysis: true,
                colorResponse: false,
                visualizerStyle: "ribbons"
            },
            tools: {
                osd: true,
                clipboardHistory: false,
                captureOcr: true
            },
            session: {
                lockOnIdle: true,
                idleLockSeconds: 900,
                screenOffOnIdle: true,
                screenOffSeconds: 1200,
                lockBeforeSuspend: true
            },
            integration: {
                applicationTheme: "dark"
            },
            hardware: {
                backgroundLeft: "",
                backgroundRight: ""
            }
        }
    }

    function isObject(value) {
        return value !== null && typeof value === "object" && !Array.isArray(value)
    }

    function boolOr(value, fallback) {
        return typeof value === "boolean" ? value : fallback
    }

    function boundedNumber(value, fallback, minimum, maximum) {
        var number = Number(value)
        if (!isFinite(number)) number = fallback
        return Math.max(minimum, Math.min(maximum, number))
    }

    function oneOf(value, allowed, fallback) {
        return allowed.indexOf(String(value)) >= 0 ? String(value) : fallback
    }

    function stringOr(value, fallback) {
        return typeof value === "string" ? value : fallback
    }

    function stringsOr(value, fallback) {
        if (!Array.isArray(value)) return fallback.slice()
        var result = []
        for (var i = 0; i < value.length && result.length < 8; ++i) {
            if (typeof value[i] !== "string") continue
            var candidate = value[i].trim()
            if (candidate.length === 0 || candidate.length > 96) continue
            if (result.indexOf(candidate) < 0) result.push(candidate)
        }
        return result
    }

    function normalize(input) {
        var old = isObject(input) ? input : {}
        var oldAppearance = isObject(old.appearance) ? old.appearance : {}
        var oldBackground = isObject(old.background) ? old.background : {}
        var oldComponents = isObject(old.components) ? old.components : {}
        var oldDesktop = isObject(old.desktop) ? old.desktop : {}
        var oldAtlas = isObject(old.atlas) ? old.atlas : {}
        var oldMedia = isObject(old.media) ? old.media : {}
        var oldTools = isObject(old.tools) ? old.tools : {}
        var oldSession = isObject(old.session) ? old.session : {}
        var oldIntegration = isObject(old.integration) ? old.integration : {}
        var oldHardware = isObject(old.hardware) ? old.hardware : {}
        var defaultFavorites = defaultsForFavorites()
        var defaults = defaultState()

        var legacyDockEnabled = boolOr(oldDesktop.dockEnabled, defaults.desktop.dockEnabled)
        var legacyDockMode = oneOf(oldDesktop.dockMode,
                                   ["persistent", "floating", "auto-hide", "smart", "disabled"], "")
        if (legacyDockMode.length === 0) {
            legacyDockMode = !legacyDockEnabled ? "disabled"
                : boolOr(oldDesktop.dockAutoHide, false) ? "auto-hide" : "persistent"
        }
        if (!legacyDockEnabled) legacyDockMode = "disabled"

        // Version 1 was flat. Read it once and emit only the version 2 shape.
        var legacyBackground = oldBackground.set !== undefined
            ? oldBackground.set : old.backgroundSet
        var legacyBarHeight = oldAppearance.barHeight !== undefined
            ? oldAppearance.barHeight : old.barHeight
        var legacyInset = oldAppearance.barInsetTop !== undefined
            ? oldAppearance.barInsetTop : old.barInsetTop
        var legacyDensity = oldAppearance.density !== undefined
            ? oldAppearance.density : old.density
        var legacyMotion = oldAppearance.motion !== undefined
            ? oldAppearance.motion : old.motion
        var legacyMedia = oldComponents.showMedia !== undefined
            ? oldComponents.showMedia : old.showMedia
        var legacyNetwork = oldComponents.showNetwork !== undefined
            ? oldComponents.showNetwork : old.showNetwork
        var density = oneOf(legacyDensity, ["compact", "balanced", "open"], defaults.appearance.density)
        var defaultHeight = density === "open" ? 72 : density === "balanced" ? 68 : 64
        var height = legacyBarHeight === undefined ? defaultHeight
            : Math.round(boundedNumber(legacyBarHeight, defaultHeight, 52, 72))

        return {
            schemaVersion: preferences.currentSchema,
            appearance: {
                palette: oneOf(oldAppearance.palette, ["after-hours", "paper-night"], defaults.appearance.palette),
                accent: oneOf(oldAppearance.accent, ["coral", "rose", "gold", "violet"], defaults.appearance.accent),
                surfaceOpacity: boundedNumber(oldAppearance.surfaceOpacity, defaults.appearance.surfaceOpacity, 0.72, 0.98),
                density: density,
                barHeight: height,
                barInsetTop: Math.round(boundedNumber(legacyInset, defaults.appearance.barInsetTop, 0, 14)),
                barPosition: oneOf(oldAppearance.barPosition !== undefined ? oldAppearance.barPosition : old.barPosition,
                                   ["top", "bottom"], defaults.appearance.barPosition),
                motion: boolOr(legacyMotion, defaults.appearance.motion),
                motionScale: boundedNumber(oldAppearance.motionScale, defaults.appearance.motionScale, 0.5, 1.5),
                reducedMotion: boolOr(oldAppearance.reducedMotion, defaults.appearance.reducedMotion)
            },
            background: {
                set: oneOf(legacyBackground, ["pigment-room", "nocturne-field", "nocturne-litho", "custom"], defaults.background.set)
            },
            components: {
                showMedia: boolOr(legacyMedia, defaults.components.showMedia),
                showNetwork: boolOr(legacyNetwork, defaults.components.showNetwork),
                showClock: boolOr(oldComponents.showClock, defaults.components.showClock),
                showWorkspaces: boolOr(oldComponents.showWorkspaces, defaults.components.showWorkspaces)
            },
            desktop: {
                contextualDesk: boolOr(oldDesktop.contextualDesk, defaults.desktop.contextualDesk),
                contextualMedia: boolOr(oldDesktop.contextualMedia, defaults.desktop.contextualMedia),
                canvasEnabled: boolOr(oldDesktop.canvasEnabled, defaults.desktop.canvasEnabled),
                canvasLayout: oneOf(oldDesktop.canvasLayout, ["orbit", "editorial"], defaults.desktop.canvasLayout),
                dockEnabled: legacyDockMode !== "disabled",
                dockMode: legacyDockMode,
                // Kept as a compatibility field for schema 10 consumers.
                // New code reads dockMode instead of combining booleans.
                dockAutoHide: legacyDockMode === "auto-hide",
                dockShowOpenWindows: boolOr(oldDesktop.dockShowOpenWindows, defaults.desktop.dockShowOpenWindows),
                dockFavorites: stringsOr(oldDesktop.dockFavorites, defaultFavorites)
            },
            atlas: {
                previews: boolOr(oldAtlas.previews, defaults.atlas.previews)
            },
            media: {
                listeningRoom: boolOr(oldMedia.listeningRoom, defaults.media.listeningRoom),
                visualizer: boolOr(oldMedia.visualizer, defaults.media.visualizer),
                audioAnalysis: boolOr(oldMedia.audioAnalysis, defaults.media.audioAnalysis),
                colorResponse: boolOr(oldMedia.colorResponse, defaults.media.colorResponse),
                visualizerStyle: oneOf(oldMedia.visualizerStyle, ["ribbons", "orbit", "quiet"], defaults.media.visualizerStyle)
            },
            tools: {
                osd: boolOr(oldTools.osd, defaults.tools.osd),
                clipboardHistory: boolOr(oldTools.clipboardHistory, defaults.tools.clipboardHistory),
                captureOcr: boolOr(oldTools.captureOcr, defaults.tools.captureOcr)
            },
            session: {
                lockOnIdle: boolOr(oldSession.lockOnIdle, defaults.session.lockOnIdle),
                idleLockSeconds: Math.round(boundedNumber(oldSession.idleLockSeconds, defaults.session.idleLockSeconds, 120, 7200)),
                screenOffOnIdle: boolOr(oldSession.screenOffOnIdle, defaults.session.screenOffOnIdle),
                screenOffSeconds: Math.round(boundedNumber(oldSession.screenOffSeconds, defaults.session.screenOffSeconds, 300, 14400)),
                lockBeforeSuspend: boolOr(oldSession.lockBeforeSuspend, defaults.session.lockBeforeSuspend)
            },
            integration: {
                applicationTheme: oneOf(oldIntegration.applicationTheme, ["dark", "system"], defaults.integration.applicationTheme)
            },
            hardware: {
                backgroundLeft: stringOr(oldHardware.backgroundLeft, ""),
                backgroundRight: stringOr(oldHardware.backgroundRight, "")
            }
        }
    }

    function defaultsForFavorites() {
        return ["kitty", "dolphin", "firefox"]
    }

    function serialized(value) {
        return JSON.stringify(value, null, 2) + "\n"
    }

    function copyState(value) {
        return JSON.parse(JSON.stringify(value))
    }

    function saveState(nextState) {
        var safeState = normalize(nextState)
        state = safeState
        saving = true
        status = "Saving preferences"
        ignoreFileChanges = true
        file.setText(serialized(safeState))
    }

    function renderSessionConfig() {
        var script = Quickshell.env("AFTER_HOURS_SESSION_SCRIPT")
        if (script && script.length > 0)
            Quickshell.execDetached([script, "render"])
    }

    function renderApplicationProfile() {
        var script = Quickshell.env("AFTER_HOURS_APPLICATION_PROFILE_SCRIPT")
        if (script && script.length > 0)
            Quickshell.execDetached([script, "render"])
    }

    function loadText(text) {
        var parsed
        try {
            parsed = JSON.parse(text)
        } catch (error) {
            status = "Invalid file recovered"
            pendingRecovery = true
            backupInvalidFile()
            ready = true
            return
        }

        var normalized = normalize(parsed)
        state = normalized
        ready = true
        status = "Preferences loaded"
        if (Number(parsed.schemaVersion || 1) !== currentSchema || !isObject(parsed.appearance))
            saveState(normalized)
    }

    function recoverMissingFile() {
        state = defaultState()
        ready = true
        status = "Defaults restored"
        saveState(state)
    }

    function backupInvalidFile() {
        invalidBackup.command = ["cp", "--", sourcePath, sourcePath + ".invalid"]
        invalidBackup.running = true
    }

    function setValue(section, key, value) {
        var next = copyState(state)
        if (!isObject(next[section])) next[section] = {}
        next[section][key] = value
        saveState(next)
    }

    function applyPatch(patch) {
        var next = copyState(state)
        var sections = ["appearance", "background", "components", "desktop", "atlas", "media", "tools", "session", "integration", "hardware"]
        for (var i = 0; i < sections.length; ++i) {
            var section = sections[i]
            if (isObject(patch[section])) {
                var keys = Object.keys(patch[section])
                for (var j = 0; j < keys.length; ++j)
                    next[section][keys[j]] = patch[section][keys[j]]
            }
        }
        saveState(next)
    }

    function resetDefaults() {
        saveState(defaultState())
        status = "Defaults restored"
    }

    function portableState() {
        var portable = copyState(state)
        portable.hardware.backgroundLeft = ""
        portable.hardware.backgroundRight = ""
        return portable
    }

    function exportProfile(path) {
        if (!path || path.length === 0) return
        profileExport.path = path
        profileExport.setText(serialized(portableState()))
        status = "Exporting portable profile"
    }

    function importProfile(path) {
        if (!path || path.length === 0) return
        importing = true
        profileImport.path = path
        profileImport.reload()
    }

    function finishImport(text) {
        importing = false
        var parsed
        try {
            parsed = JSON.parse(text)
        } catch (error) {
            status = "Profile rejected: invalid JSON"
            return
        }
        if (!isObject(parsed) || !isObject(parsed.appearance) || !isObject(parsed.components)) {
            status = "Profile rejected: unsupported schema"
            return
        }
        var next = normalize(parsed)
        // Portable profiles cannot silently overwrite machine-local images.
        next.hardware.backgroundLeft = state.hardware.backgroundLeft
        next.hardware.backgroundRight = state.hardware.backgroundRight
        saveState(next)
        status = "Portable profile imported"
        profileImport.path = ""
    }

    function backgroundSource(setName, side) {
        if (setName === "custom") {
            var localPath = side === "left" ? backgroundLeft : backgroundRight
            return localPath.length > 0 ? localPath : ""
        }
        return assetRoot + "/" + setName + "-" + side + ".png"
    }

    function pathFromUrl(value) {
        var text = String(value || "")
        if (text.indexOf("file://") === 0)
            return decodeURIComponent(text.replace(/^file:\/\//, ""))
        return text
    }

    property var file: FileView {
        id: file
        path: preferences.sourcePath
        atomicWrites: true
        watchChanges: true
        printErrors: false
        onLoaded: preferences.loadText(text())
        onLoadFailed: preferences.recoverMissingFile()
        onFileChanged: {
            if (!preferences.ignoreFileChanges) reload()
            preferences.ignoreFileChanges = false
        }
        onSaved: {
            preferences.saving = false
            preferences.status = "Preferences saved"
            preferences.ignoreFileChanges = false
            preferences.renderSessionConfig()
            preferences.renderApplicationProfile()
        }
        onSaveFailed: {
            preferences.saving = false
            preferences.status = "Save failed; previous file kept"
            preferences.ignoreFileChanges = false
        }
    }

    property var profileExport: FileView {
        id: profileExport
        atomicWrites: true
        printErrors: false
        onSaved: preferences.status = "Portable profile exported"
        onSaveFailed: preferences.status = "Profile export failed"
    }

    property var profileImport: FileView {
        id: profileImport
        printErrors: false
        onLoaded: preferences.finishImport(text())
        onLoadFailed: {
            preferences.importing = false
            preferences.status = "Profile could not be read"
            profileImport.path = ""
        }
    }

    property var invalidBackup: Process {
        id: invalidBackup
        running: false
        onExited: {
            if (preferences.pendingRecovery) {
                preferences.pendingRecovery = false
                preferences.saveState(preferences.defaultState())
            }
        }
    }
}
