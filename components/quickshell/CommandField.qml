import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "./ui" as Ui

// First-use orientation and command surface. It is intentionally a field of
// actions, not a settings dashboard: every row either invokes a real shell
// operation or documents a real compositor binding.
Item {
    id: field

    required property var shell
    required property var theme

    focus: true

    property var actions: [
        { key: "SUPER + SPACE", title: "Find an application", detail: "Search desktop entries and launch one.", action: "launcher" },
        { key: "SUPER + Q", title: "Open a terminal", detail: "Start Kitty in the current context.", action: "terminal" },
        { key: "SUPER + E", title: "Open files", detail: "Start the configured file manager.", action: "files" },
        { key: "ALT + TAB", title: "Move between windows", detail: "Cycle through real windows without opening a panel.", action: "cycle" },
        { key: "SUPER + TAB", title: "See the workspace field", detail: "Open Atlas for windows, workspaces and monitors.", action: "atlas" },
        { key: "SUPER + F", title: "Enter fullscreen", detail: "Toggle the active window's fullscreen state.", action: "fullscreen" },
        { key: "ALT + F4", title: "Close the focused window", detail: "Send a normal close request to the active application.", action: "close" },
        { key: "SUPER + L", title: "Lock the session", detail: "Use the real system lock path.", action: "lock" }
    ]

    Keys.onEscapePressed: function(event) {
        shell.closeOverlays()
        event.accepted = true
    }

    function run(action) {
        if (action === "launcher") shell.toggleLauncher()
        else if (action === "terminal") shell.openTerminal()
        else if (action === "files") shell.openFileManager()
        else if (action === "atlas") shell.toggleAtlas()
        else if (action === "fullscreen") shell.toggleFullscreen()
        else if (action === "close") shell.closeFocusedWindow()
        else if (action === "lock") shell.lockSession()
        else if (action === "cycle") shell.closeOverlays()
    }

    Rectangle {
        anchors.fill: parent
        color: theme.plum
    }
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: theme.line
        border.width: 1
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: field.shell.closeOverlays()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 56
        spacing: 48

        ColumnLayout {
            Layout.preferredWidth: Math.min(470, field.width * 0.34)
            Layout.fillHeight: true
            spacing: 20

            Text {
                text: "FIELD GUIDE"
                color: theme.accent
                font.family: theme.numericFont
                font.pixelSize: 11
                font.letterSpacing: 2.4
            }
            Text {
                text: "Start here."
                color: theme.paper
                font.family: theme.displayFont
                font.pixelSize: 54
                font.bold: true
            }
            Text {
                text: "After Hours keeps the compositor's power close, but the first moves should be visible. Use a familiar shortcut, click an action, or press Escape to return."
                color: theme.muted
                font.family: theme.bodyFont
                font.pixelSize: 17
                lineHeight: 1.22
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            Text {
                text: "DISCOVERABILITY IS PART OF THE DESKTOP"
                color: theme.glow
                font.family: theme.numericFont
                font.pixelSize: 10
                font.letterSpacing: 1.1
            }
            Text {
                text: "No action here terminates a process. Closing a window sends the same graceful request as Alt+F4. Session power actions remain behind SESSION and confirmation."
                color: theme.muted
                font.family: theme.bodyFont
                font.pixelSize: 12
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Item { Layout.fillHeight: true }
            Text { text: "ESC  CLOSE"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
        }

        Rectangle { Layout.fillHeight: true; width: 1; color: theme.line }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "EVERYDAY MOVES"
                    color: theme.paper
                    font.family: theme.displayFont
                    font.pixelSize: 23
                    font.bold: true
                    Layout.fillWidth: true
                }
                Ui.AHIconButton { theme: field.theme; glyph: "×"; hint: "Close field guide"; onClicked: field.shell.closeOverlays() }
            }
            Text {
                text: "The same actions work from the keyboard and from this guide."
                color: theme.muted
                font.family: theme.bodyFont
                font.pixelSize: 12
            }

            ListView {
                id: actionList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: field.actions
                delegate: Item {
                    required property var modelData
                    width: actionList.width
                    height: 64

                    Rectangle {
                        anchors.fill: parent
                        color: actionMouse.containsMouse ? theme.panelRaised : "transparent"
                        border.color: actionMouse.containsMouse ? theme.accent : theme.line
                        border.width: actionMouse.containsMouse ? 1 : 0
                    }
                    Text {
                        x: 16
                        y: 13
                        text: modelData.key
                        color: theme.accent
                        font.family: theme.numericFont
                        font.pixelSize: 11
                        font.bold: true
                    }
                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 166
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text { text: modelData.title; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 14; font.bold: true }
                        Text { text: modelData.detail; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; elide: Text.ElideRight; width: parent.width }
                    }
                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: field.run(modelData.action)
                    }
                }
            }
        }
    }
}
