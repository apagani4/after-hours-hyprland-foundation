import QtQuick
import Quickshell
import Quickshell.Widgets

// One resolver for three different icon roles:
// - application icons keep the application's themed identity;
// - shell actions use a named system symbol and a readable glyph fallback;
// - unknown running windows get a quiet, explicit fallback rather than a
//   misleading initial that looks like a missing asset.
Item {
    id: icon

    property string iconName: ""
    property string fallbackIcon: ""
    property string fallbackGlyph: "•"
    property string label: ""
    property bool application: false
    property var theme

    implicitWidth: 24
    implicitHeight: 24

    function sourceFor(value) {
        var candidate = String(value || "")
        if (candidate.length === 0) return ""
        if (candidate.indexOf("image://") === 0
                || candidate.indexOf("file://") === 0)
            return candidate
        if (candidate.indexOf("/") === 0)
            return "file://" + candidate
        return Quickshell.hasThemeIcon(candidate)
            ? Quickshell.iconPath(candidate, true) : ""
    }

    readonly property string resolvedSource: {
        var primary = sourceFor(icon.iconName)
        return primary.length > 0 ? primary : sourceFor(icon.fallbackIcon)
    }

    IconImage {
        anchors.fill: parent
        source: icon.resolvedSource
        visible: icon.resolvedSource.length > 0
        asynchronous: true
    }

    Text {
        anchors.centerIn: parent
        visible: icon.resolvedSource.length === 0
        text: icon.application
            ? String(icon.label || icon.iconName || "?").slice(0, 1).toUpperCase()
            : icon.fallbackGlyph
        color: icon.theme ? icon.theme.paper : "#F5EBF2"
        font.family: icon.theme ? icon.theme.displayFont : "Noto Sans"
        font.pixelSize: icon.application ? Math.max(12, Math.round(parent.height * 0.58)) : Math.max(14, Math.round(parent.height * 0.68))
        font.bold: true
    }
}
