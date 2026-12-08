import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "./" as Local
import "./ui" as Ui

Item {
    id: deck

    required property var shell
    required property var theme

    focus: true
    Keys.onEscapePressed: function(event) { shell.closeOverlays(); event.accepted = true }

    Rectangle {
        anchors.fill: parent
        color: theme.plum
        MouseArea { anchors.fill: parent; onClicked: deck.shell.closeOverlays() }
    }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(1020, parent.width - 92)
        height: Math.min(700, parent.height - 110)
        color: theme.panel
        border.color: theme.line
        border.width: 1
        MouseArea { anchors.fill: parent; onClicked: mouse.accepted = true }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 30
            spacing: 20

            RowLayout {
                Layout.fillWidth: true
                Text { text: "EVERYDAY"; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 28; font.bold: true; Layout.fillWidth: true }
                Text { text: "RESPONSE INSTRUMENTS"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.2 }
                Ui.AHIconButton { theme: deck.theme; glyph: "×"; hint: "Close everyday tools"; onClicked: deck.shell.closeOverlays() }
            }
            Text { text: "CAPTURE · OCR · ATTENTION · CLIPBOARD / LOCAL ACTIONS"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 0.8; Layout.fillWidth: true }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 28

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14
                    Text { text: "CAPTURE / TRANSLATE"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
                    Text { text: "Wayland capture stays local. Choose a target, then copy or save the result."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 12; wrapMode: Text.WordWrap; Layout.fillWidth: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Ui.AHButton { theme: deck.theme; text: "REGION"; marker: "⌁"; editorial: false; Layout.fillWidth: true; onClicked: deck.shell.runCapture("region") }
                        Ui.AHButton { theme: deck.theme; text: "WINDOW"; marker: "□"; editorial: false; Layout.fillWidth: true; onClicked: deck.shell.runCapture("window") }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Ui.AHButton { theme: deck.theme; text: "MONITOR"; marker: "＋"; editorial: false; Layout.fillWidth: true; onClicked: deck.shell.runCapture("screen") }
                        Ui.AHButton { theme: deck.theme; text: "OCR REGION"; marker: "T"; editorial: false; enabled: deck.shell.preferences.captureOcrEnabled; Layout.fillWidth: true; onClicked: deck.shell.runCapture("ocr") }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                    Text { text: "COPY + SAVE are available for captures. Annotation is intentionally absent until a redistributable editor is selected."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Item { Layout.fillHeight: true }
                }

                Rectangle { Layout.fillHeight: true; width: 1; color: theme.line }

                ColumnLayout {
                    Layout.preferredWidth: 410
                    Layout.fillHeight: true
                    spacing: 14
                    Text { text: "ATTENTION"; color: theme.accentAlt; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.0 }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: shell.notificationCount > 0 ? String(shell.notificationCount).padStart(2, "0") : "—"; color: theme.paper; font.family: theme.numericFont; font.pixelSize: 32; font.bold: true; Layout.preferredWidth: 64 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Text { text: shell.notificationCount > 0 ? "NOTIFICATIONS WAITING" : "NO NEW NOTIFICATIONS"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; font.bold: true }
                            Text { text: shell.doNotDisturb ? "QUIET HOURS / ON" : "QUIET HOURS / OFF"; color: shell.doNotDisturb ? theme.glow : theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Ui.AHButton { theme: deck.theme; text: "OPEN ATTENTION"; marker: "◌"; editorial: false; Layout.fillWidth: true; onClicked: deck.shell.openNotifications() }
                        Ui.AHButton { theme: deck.theme; text: shell.doNotDisturb ? "QUIET ON" : "QUIET OFF"; marker: "∿"; tone: shell.doNotDisturb ? "selected" : "quiet"; editorial: false; onClicked: deck.shell.toggleDoNotDisturb() }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                    Loader {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        active: true
                        sourceComponent: clipboardComponent
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; Layout.fillWidth: true }
                Text { text: shell.captureScript.length > 0 ? "CAPTURE READY" : "CAPTURE SCRIPT NOT EXPORTED"; color: shell.captureScript.length > 0 ? theme.accent : theme.muted; font.family: theme.numericFont; font.pixelSize: 10 }
            }
        }
    }

    Component {
        id: clipboardComponent
        Local.ClipboardShelf {
            shell: deck.shell
            theme: deck.theme
        }
    }
}
