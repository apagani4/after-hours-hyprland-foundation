import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "./ui" as Ui

Item {
    id: deck

    required property var shell
    required property var theme

    focus: true
    Keys.onEscapePressed: function(event) {
        shell.closeOverlays()
        event.accepted = true
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_L) {
            shell.requestSessionAction("lock")
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            shell.closeOverlays()
            event.accepted = true
        }
    }

    Rectangle {
        anchors.fill: parent
        color: theme.inkDeep
        MouseArea { anchors.fill: parent; onClicked: deck.shell.closeOverlays() }
    }

    // This is a session command surface, not a lock screen. Authentication
    // remains delegated to hyprlock/logind; the surface never imitates it.
    Rectangle {
        id: field
        anchors.centerIn: parent
        width: Math.min(1080, parent.width - 96)
        height: Math.min(620, parent.height - 110)
        color: theme.panel
        border.color: theme.line
        border.width: 1
        MouseArea { anchors.fill: parent; onClicked: mouse.accepted = true }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 34
            spacing: 34

            ColumnLayout {
                Layout.preferredWidth: 310
                Layout.fillHeight: true
                spacing: 18

                Text { text: "SESSION"; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 42; font.bold: true }
                Text { text: "A quiet control surface for leaving the field safely."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 14; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "CURRENT STATE"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.2 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "HYPRLAND"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 14; Layout.fillWidth: true }
                    Text { text: "UWSM / SESSION"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "INHIBITORS"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 14; Layout.fillWidth: true }
                    Text { text: String(shell.sessionInhibitorCount).padStart(2, "0"); color: shell.sessionInhibitorCount > 0 ? theme.glow : theme.muted; font.family: theme.numericFont; font.pixelSize: 20; font.bold: true }
                }
                Text { text: shell.sessionInhibitorCount > 0 ? "A running application has asked to remain active." : "No active idle inhibitors reported."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Item { Layout.fillHeight: true }
                Text { text: "LOCK SCREEN / HYPRLOCK"; color: theme.accentAlt; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
                Text { text: "Locking delegates authentication to PAM through the installed locker. No password is read by After Hours."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: theme.line }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 13

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "LEAVE / RESUME"; color: theme.accentAlt; font.family: theme.numericFont; font.pixelSize: 11; font.letterSpacing: 1.2; Layout.fillWidth: true }
                    Ui.AHIconButton { theme: deck.theme; glyph: "×"; hint: "Close session actions"; onClicked: deck.shell.closeOverlays() }
                }
                Text { text: "Lock is immediate. Power and session actions need a second press."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 12; Layout.fillWidth: true }

                GridLayout {
                    columns: 2
                    Layout.fillWidth: true
                    columnSpacing: 10
                    rowSpacing: 10

                    Ui.AHButton {
                        text: "LOCK NOW"
                        marker: "◉"
                        tone: "primary"
                        editorial: false
                        Layout.fillWidth: true
                        onClicked: deck.shell.requestSessionAction("lock")
                    }
                    Ui.AHButton {
                        text: deck.shell.pendingSessionAction === "suspend" ? "CONFIRM SUSPEND" : "SUSPEND"
                        marker: "↓"
                        tone: deck.shell.pendingSessionAction === "suspend" ? "selected" : "quiet"
                        editorial: false
                        Layout.fillWidth: true
                        onClicked: deck.shell.requestSessionAction("suspend")
                    }
                    Ui.AHButton {
                        text: deck.shell.pendingSessionAction === "logout" ? "CONFIRM LOG OUT" : "LOG OUT"
                        marker: "↗"
                        tone: deck.shell.pendingSessionAction === "logout" ? "selected" : "quiet"
                        editorial: false
                        Layout.fillWidth: true
                        onClicked: deck.shell.requestSessionAction("logout")
                    }
                    Ui.AHButton {
                        text: deck.shell.pendingSessionAction === "reboot" ? "CONFIRM RESTART" : "RESTART"
                        marker: "↻"
                        tone: deck.shell.pendingSessionAction === "reboot" ? "selected" : "quiet"
                        editorial: false
                        Layout.fillWidth: true
                        onClicked: deck.shell.requestSessionAction("reboot")
                    }
                    Ui.AHButton {
                        text: deck.shell.pendingSessionAction === "poweroff" ? "CONFIRM POWER OFF" : "POWER OFF"
                        marker: "○"
                        tone: deck.shell.pendingSessionAction === "poweroff" ? "selected" : "quiet"
                        editorial: false
                        Layout.fillWidth: true
                        onClicked: deck.shell.requestSessionAction("poweroff")
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: deck.shell.pendingSessionAction.length > 0 ? "SECOND PRESS CONFIRMS / ESC CANCELS" : "ACTIONS ARE LOCAL / NO REMOTE OR PASSWORD OPERATIONS"; color: deck.shell.pendingSessionAction.length > 0 ? theme.glow : theme.muted; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 0.8; Layout.fillWidth: true }
                Item { Layout.fillHeight: true }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "ESC  CLOSE"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; Layout.fillWidth: true }
                    Text { text: Qt.formatTime(new Date(), "hh:mm"); color: theme.paper; font.family: theme.numericFont; font.pixelSize: 18; font.bold: true }
                }
            }
        }
    }
}
