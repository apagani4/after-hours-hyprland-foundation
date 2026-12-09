import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: icon
    property string iconName: ""
    property string desktopId: ""
    property string fallbackIcon: "application-x-executable"
    property string fallback: "•"
    property color foreground: "#F8F0E7"
    property int size: 40
    width: size
    height: size

    function sourceFor(name) {
        var value = String(name || "")
        if (value.length === 0) return ""
        var path = ""
        try { path = String(Quickshell.iconPath(value, true) || "") } catch (error) {}
        if (path.length > 0) return path
        try {
            if (Quickshell.hasThemeIcon(value)) return Quickshell.iconPath(value, true)
        } catch (error2) {}
        return ""
    }

    function source() {
        var primary = sourceFor(icon.iconName)
        if (primary.length > 0) return primary
        if (icon.desktopId.length > 0) {
            try {
                var entry = DesktopEntries.byId(icon.desktopId)
                if (entry && entry.icon) {
                    var entryPath = sourceFor(String(entry.icon))
                    if (entryPath.length > 0) return entryPath
                }
            } catch (error3) {}
        }
        return sourceFor(icon.fallbackIcon)
    }

    readonly property string sourcePath: source()

    IconImage {
        anchors.fill: parent
        source: icon.sourcePath
        visible: icon.sourcePath.length > 0
        asynchronous: true
        smooth: true
    }

    Text {
        anchors.centerIn: parent
        visible: icon.sourcePath.length === 0
        text: icon.fallback
        color: icon.foreground
        font.family: "Noto Sans"
        font.pixelSize: Math.max(16, Math.round(icon.size * 0.54))
        font.bold: true
    }
}
