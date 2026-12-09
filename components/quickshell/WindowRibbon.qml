import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

// A taskbar-like strip without a second resident surface. It exposes the
// windows that actually belong to this monitor and delegates activation to
// Hyprland's real toplevel object.
Item {
    id: ribbon

    required property var shell
    required property var theme
    required property var monitor

    property var windows: {
        var result = []
        var workspaces = Hyprland.workspaces.values
        for (var i = 0; i < workspaces.length; ++i) {
            var workspace = workspaces[i]
            if (!workspace || !workspace.monitor || !ribbon.monitor
                    || workspace.monitor.name !== ribbon.monitor.name)
                continue
            var toplevels = workspace.toplevels ? workspace.toplevels.values : []
            for (var j = 0; j < toplevels.length; ++j) {
                if (toplevels[j] && toplevels[j].mapped !== false)
                    result.push(toplevels[j])
            }
        }
        return result
    }

    implicitWidth: Math.min(356, windows.length * 116)
    implicitHeight: 40
    visible: windows.length > 0

    function titleFor(toplevel) {
        var title = String(toplevel.title || "")
        if (title.length === 0) return String(toplevel.appId || "WINDOW")
        return title.length > 22 ? title.slice(0, 21) + "…" : title
    }

    function appFor(toplevel) {
        var app = String(toplevel.appId || "")
        return app.length > 16 ? app.slice(0, 15) + "…" : app.toUpperCase()
    }

    function activate(toplevel) {
        var address = String(toplevel && toplevel.address || "")
        if (!/^0x[0-9a-fA-F]+$/.test(address)) return
        if (toplevel.activate) toplevel.activate()
    }

    Row {
        anchors.fill: parent
        spacing: 5

        Repeater {
            model: ribbon.windows.slice(0, 3)

            delegate: Item {
                required property var modelData
                required property int index
                width: 112
                height: 40

                Rectangle {
                    anchors.fill: parent
                    color: modelData.activated ? theme.panelRaised : "transparent"
                    border.color: modelData.activated ? theme.accent : theme.line
                    border.width: modelData.activated ? 1 : 0
                }
                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: modelData.activated ? 3 : 1
                    color: modelData.activated ? theme.accent : theme.accentAlt
                    opacity: modelData.activated ? 1 : 0.72
                }
                IconImage {
                    id: icon
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20
                    source: modelData.appId && Quickshell.hasThemeIcon(modelData.appId)
                        ? Quickshell.iconPath(modelData.appId) : ""
                    visible: source.length > 0
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: icon.visible ? 38 : 10
                    anchors.right: parent.right
                    anchors.rightMargin: 7
                    y: 7
                    text: ribbon.titleFor(modelData)
                    color: modelData.activated ? theme.paper : theme.ink
                    font.family: theme.bodyFont
                    font.pixelSize: 11
                    font.bold: modelData.activated
                    elide: Text.ElideRight
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: icon.visible ? 38 : 10
                    anchors.right: parent.right
                    anchors.rightMargin: 7
                    y: 24
                    text: ribbon.appFor(modelData)
                    color: theme.muted
                    font.family: theme.numericFont
                    font.pixelSize: 8
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: windowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ribbon.activate(modelData)
                }
                ToolTip.visible: windowMouse.containsMouse
                ToolTip.text: String(modelData.title || modelData.appId || "Open window")
            }
        }

        Text {
            visible: ribbon.windows.length > 3
            width: 30
            height: 40
            text: "+" + (ribbon.windows.length - 3)
            color: theme.muted
            font.family: theme.numericFont
            font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
