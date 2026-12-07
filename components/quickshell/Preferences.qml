import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: preferences

    // The development launcher points at the repository source of truth.
    // Installed shells can use their copied sibling file, or an explicit
    // AFTER_HOURS_PREFERENCES override without hard-coded home paths.
    readonly property string sourcePath: {
        var overridePath = Quickshell.env("AFTER_HOURS_PREFERENCES")
        return overridePath && overridePath.length > 0
            ? overridePath
            : Quickshell.shellPath("preferences.json")
    }

    readonly property string backgroundSet: values.backgroundSet
    readonly property int barHeight: Math.max(52, Math.min(72, values.barHeight))
    readonly property int barInsetTop: Math.max(0, Math.min(14, values.barInsetTop))
    readonly property string density: values.density
    readonly property bool motion: values.motion
    readonly property bool showMedia: values.showMedia
    readonly property bool showNetwork: values.showNetwork
    readonly property string barPosition: values.barPosition

    property var values: JsonAdapter {
        property string backgroundSet: "pigment-room"
        property int barHeight: 58
        property int barInsetTop: 6
        property string density: "compact"
        property bool motion: true
        property bool showMedia: true
        property bool showNetwork: true
        property string barPosition: "top"
    }

    property var file: FileView {
        path: preferences.sourcePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: preferences.values
    }
}
