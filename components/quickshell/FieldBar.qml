import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland
import "./" as Local
import Quickshell.Widgets
import Quickshell.Services.SystemTray

Item {
    id: bar

    required property var shell
    required property var theme
    required property var monitor

    function workspaceWindows(id) {
        var values = Hyprland.workspaces.values
        for (var i = 0; i < values.length; ++i) {
            if (values[i].id === id) return values[i].windows || 0
        }
        return 0
    }

    property bool focused: shell.activeMonitorName
        && monitor && monitor.name === shell.activeMonitorName

    Rectangle {
        anchors.fill: parent
        color: bar.theme.panel
    }

    // A small registration mark gives the bar a physical beginning without
    // turning the desktop into a branded product panel.
    Rectangle { x: bar.theme.barInsetX; y: 13; width: 4; height: 30; color: bar.theme.accent; rotation: -7 }
    Rectangle { x: bar.theme.barInsetX + 8; y: 15; width: 2; height: 25; color: bar.theme.glow; rotation: 7; opacity: 0.72 }
    Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: bar.theme.hairline }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: bar.theme.barInsetX + 28
        anchors.rightMargin: bar.theme.barInsetX
        anchors.topMargin: bar.theme.barInsetTop
        anchors.bottomMargin: bar.theme.barInsetTop
        spacing: 20

        Row {
            Layout.preferredWidth: bar.shell.preferences.showWorkspaces ? 306 : 0
            visible: bar.shell.preferences.showWorkspaces
            Layout.alignment: Qt.AlignVCenter
            spacing: 4
            Repeater {
                model: 10
                delegate: Item {
                    required property int index
                    property int workspaceId: index + 1
                    property bool active: bar.monitor && bar.monitor.activeWorkspace
                        && bar.monitor.activeWorkspace.id === workspaceId
                    property int windows: bar.workspaceWindows(workspaceId)
                    width: 26
                    height: 40
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 3
                        text: String(parent.workspaceId).padStart(2, "0")
                        color: parent.active ? bar.theme.paper : bar.theme.muted
                        font.family: "Noto Sans"
                        font.pixelSize: parent.active ? 14 : 13
                        font.bold: parent.active
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: parent.active ? 22 : parent.windows > 0 ? 7 : 2
                        height: parent.active ? 3 : 1
                        color: parent.active ? bar.theme.accent : parent.windows > 0 ? bar.theme.accentAlt : bar.theme.line
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: parent.opacity = 0.72
                        onExited: parent.opacity = 1
                        onClicked: bar.shell.dispatchWorkspace(parent.workspaceId)
                    }
                }
            }
        }

        Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 30; color: bar.theme.line }

        // The bar becomes a place to return to running work, not only a
        // launch strip. The ribbon is empty when the monitor has no windows
        // and delegates activation to Hyprland's real toplevel objects.
        Local.WindowRibbon {
            id: windowRibbon
            shell: bar.shell
            theme: bar.theme
            monitor: bar.monitor
            // ApplicationDeck is the primary application surface. Keep the
            // compact ribbon available when the dock is explicitly disabled
            // or when a user is comparing the older composition.
            visible: !bar.shell.preferences.dockEnabled
            Layout.preferredWidth: windowRibbon.implicitWidth
            Layout.maximumWidth: 356
            Layout.alignment: Qt.AlignVCenter
        }

        Column {
            visible: bar.shell.preferences.showMedia
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                text: bar.shell.preferences.showMedia && bar.shell.activePlayer
                    ? (bar.shell.activePlayer.trackTitle || "Untitled") : "No track"
                color: bar.shell.activePlayer ? bar.theme.paper : bar.theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 14
                font.bold: !!bar.shell.activePlayer
                elide: Text.ElideRight
                width: parent.width
            }
            Text {
                text: bar.shell.preferences.showMedia && bar.shell.activePlayer
                    ? (bar.shell.activePlayer.trackArtist || bar.shell.activePlayer.identity || "MPRIS")
                    : (bar.focused ? "Workspace " + (bar.monitor && bar.monitor.activeWorkspace ? bar.monitor.activeWorkspace.id : "—") : "Secondary display")
                color: bar.theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 11
                elide: Text.ElideRight
                width: parent.width
            }
        }

        Column {
            visible: bar.shell.preferences.showClock
            Layout.preferredWidth: 182
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                anchors.right: parent.right
                text: bar.shell.clockTick >= 0 ? Qt.formatTime(new Date(), "hh:mm") : ""
                color: bar.theme.paper
                font.family: "Noto Sans"
                font.pixelSize: 17
                font.bold: true
            }
            Text {
                anchors.right: parent.right
                text: Qt.formatDate(new Date(), "ddd d MMM")
                color: bar.theme.muted
                font.family: "Noto Sans"
                font.pixelSize: 11
            }
        }

        Row {
            visible: bar.focused
            Layout.preferredWidth: 272
            Layout.alignment: Qt.AlignVCenter
            spacing: 12
            Item {
                width: 24
                height: 34
                Text { anchors.centerIn: parent; text: "?"; color: bar.shell.helpOpen ? bar.theme.accent : bar.theme.paper; font.family: bar.theme.displayFont; font.pixelSize: 20; font.bold: true }
                MouseArea { id: helpArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleHelp() }
                ToolTip.visible: helpArea.containsMouse
                ToolTip.text: "Field guide  ·  Super+F1"
            }
            Item {
                width: 24
                height: 34
                Text { anchors.centerIn: parent; text: "⌕"; color: bar.shell.launcherOpen ? bar.theme.accent : bar.theme.paper; font.family: "Noto Sans"; font.pixelSize: 24 }
                MouseArea { id: searchArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleLauncher() }
                ToolTip.visible: searchArea.containsMouse
                ToolTip.text: "Search applications  ·  Super+Space"
            }
            Item {
                width: 24
                height: 34
                Rectangle { x: 2; y: 9; width: 20; height: 2; color: bar.shell.controlOpen ? bar.theme.glow : bar.theme.paper }
                Rectangle { x: 2; y: 16; width: 20; height: 2; color: bar.shell.controlOpen ? bar.theme.glow : bar.theme.paper }
                Rectangle { x: 2; y: 23; width: 20; height: 2; color: bar.shell.controlOpen ? bar.theme.glow : bar.theme.paper }
                Rectangle { x: bar.shell.controlOpen ? 15 : 7; y: 6; width: 3; height: 8; color: bar.theme.accent }
                Rectangle { x: bar.shell.controlOpen ? 7 : 16; y: 13; width: 3; height: 8; color: bar.theme.accent }
                Rectangle { x: bar.shell.controlOpen ? 16 : 9; y: 20; width: 3; height: 8; color: bar.theme.accent }
                MouseArea { id: mixArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleControl() }
                ToolTip.visible: mixArea.containsMouse
                ToolTip.text: "Open mix"
            }
            Item {
                width: 24
                height: 34
                visible: bar.shell.preferences.listeningRoom
                Rectangle { anchors.centerIn: parent; width: 15; height: 15; radius: 7.5; color: "transparent"; border.color: bar.shell.listeningOpen ? bar.theme.glow : bar.theme.paper; border.width: 2 }
                Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: bar.theme.accent }
                Rectangle { x: 4; y: 29; width: 16; height: 1; color: bar.theme.accent; opacity: 0.7 }
                MouseArea { id: listeningArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleListeningRoom() }
                ToolTip.visible: listeningArea.containsMouse
                ToolTip.text: "Listening Room"
            }
            Item {
                width: 24
                height: 34
                Rectangle { x: 5; y: 8; width: 14; height: 14; color: "transparent"; border.color: bar.shell.everydayOpen ? bar.theme.glow : bar.theme.paper; border.width: 2; rotation: 45 }
                Rectangle { x: 9; y: 12; width: 6; height: 6; color: bar.theme.accent; rotation: -45 }
                MouseArea { id: everydayArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleEveryday() }
                ToolTip.visible: everydayArea.containsMouse
                ToolTip.text: "Everyday instruments"
            }
            Item {
                width: 24
                height: 34
                Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: "transparent"; border.color: bar.shell.settingsOpen ? bar.theme.glow : bar.theme.paper; border.width: 2 }
                Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: bar.theme.accent }
                Rectangle { x: 10; y: 7; width: 4; height: 4; color: bar.theme.accent; rotation: 45 }
                Rectangle { x: 10; y: 23; width: 4; height: 4; color: bar.theme.accent; rotation: 45 }
                MouseArea { id: studioArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleStudio() }
                ToolTip.visible: studioArea.containsMouse
                ToolTip.text: "Personalization Studio"
            }
            Item {
                width: 24
                height: 34
                Rectangle { x: 5; y: 8; width: 14; height: 14; color: "transparent"; border.color: bar.shell.atlasOpen ? bar.theme.glow : bar.theme.paper; border.width: 2; rotation: 45 }
                Rectangle { x: 10; y: 13; width: 4; height: 4; color: bar.theme.accent }
                MouseArea { id: atlasArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleAtlas() }
                ToolTip.visible: atlasArea.containsMouse
                ToolTip.text: "Workspace Atlas"
            }
            Item {
                width: 24
                height: 34
                Rectangle { anchors.centerIn: parent; width: 15; height: 15; radius: 8; color: "transparent"; border.color: bar.shell.sessionOpen ? bar.theme.glow : bar.theme.paper; border.width: 2 }
                Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 3; color: bar.theme.accent }
                MouseArea { id: sessionArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.toggleSession() }
                ToolTip.visible: sessionArea.containsMouse
                ToolTip.text: "Session actions"
            }
        }

        // Conditional real tray: no placeholder glyphs are rendered when no
        // application publishes a StatusNotifierItem.
        Row {
            visible: bar.focused && SystemTray.items.values.length > 0
            Layout.preferredWidth: Math.min(140, SystemTray.items.values.length * 28)
            Layout.alignment: Qt.AlignVCenter
            spacing: 6
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    required property var modelData
                    width: 22
                    height: 30
                    IconImage { anchors.centerIn: parent; width: 18; height: 18; source: modelData.icon }
                    MouseArea { id: trayMouse; anchors.fill: parent; hoverEnabled: true; onClicked: modelData.activate() }
                    ToolTip.visible: trayMouse.containsMouse
                    ToolTip.text: modelData.tooltipTitle || modelData.title || modelData.id
                }
            }
        }

        Row {
            Layout.preferredWidth: 166
            Layout.alignment: Qt.AlignVCenter
            spacing: 12
            Text { text: bar.shell.audioLabel; color: bar.theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
            Text { visible: bar.shell.preferences.showNetwork; text: bar.shell.networkConnected ? "NET" : "OFF"; color: bar.shell.networkConnected ? bar.theme.muted : bar.theme.accent; font.family: "Noto Sans"; font.pixelSize: 11 }
            Item {
                width: 28
                height: 30
                visible: bar.focused
                Rectangle { anchors.centerIn: parent; width: 13; height: 13; radius: 7; color: "transparent"; border.color: bar.shell.notificationCount > 0 ? bar.theme.accent : bar.theme.line; border.width: 1 }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 22; width: 7; height: 2; color: bar.shell.notificationCount > 0 ? bar.theme.accent : bar.theme.line }
                Text { anchors.centerIn: parent; text: bar.shell.notificationCount > 0 ? String(Math.min(9, bar.shell.notificationCount)) : ""; color: bar.theme.paper; font.family: bar.theme.numericFont; font.pixelSize: 8; font.bold: true }
                MouseArea { id: attentionArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.shell.openNotifications() }
                ToolTip.visible: attentionArea.containsMouse
                ToolTip.text: bar.shell.notificationCount > 0 ? "Open notifications" : "Notifications"
            }
        }
    }
}
