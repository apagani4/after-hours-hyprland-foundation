import QtQuick
import Quickshell
import "./" as Local

Scope {
    property var designTheme: Local.Theme {}

    PanelWindow {
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        anchors { top: true; left: true; right: true; bottom: true }
        color: "transparent"
        focusable: true
        Local.ComponentGallery { anchors.fill: parent; theme: designTheme }
    }
}
