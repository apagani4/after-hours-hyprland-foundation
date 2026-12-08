import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "./ui" as Ui

Item {
    id: gallery
    required property var theme

    property bool night: false
    property real level: 0.68
    property bool armed: true
    property string rhythm: "steady"
    property string query: ""
    focus: true

    Rectangle { anchors.fill: parent; color: theme.background }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: theme.line
        border.width: 1
        Rectangle { width: 220; height: 1; x: 42; y: 58; color: theme.accent }
        Rectangle { width: 1; height: 210; x: 42; y: 58; color: theme.line }
        Rectangle { width: 110; height: 1; anchors.right: parent.right; anchors.bottom: parent.bottom; color: theme.gold }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 46
        spacing: 26

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "AFTER HOURS / COMPONENT STUDY"
                color: theme.ink
                font.family: theme.displayFont
                font.pixelSize: 24
                font.bold: true
                font.letterSpacing: 1.8
                Layout.fillWidth: true
            }
            Text { text: "LIVE / KEYBOARD READY"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 11 }
            Ui.AHIconButton { theme: gallery.theme; glyph: "×"; hint: "Close gallery"; onClicked: Qt.quit() }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 26

            ColumnLayout {
                Layout.preferredWidth: 350
                Layout.fillHeight: true
                spacing: 18
                Text { text: "01 / NAVIGATION"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
                Text { text: "Controls should feel like\ninstruments, not furniture."; color: theme.ink; font.family: theme.displayFont; font.pixelSize: 27; font.bold: true; lineHeight: 1.05; Layout.fillWidth: true }
                Text { text: "Focus, hover and selection use a shared construction: hairline, marker, accent and a deliberate change of weight."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 14; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Ui.AHSearchField { theme: gallery.theme; placeholderText: "Find a surface"; text: gallery.query; onTextChanged: gallery.query = text; Layout.fillWidth: true }
                RowLayout {
                    Layout.fillWidth: true
                    Ui.AHButton { theme: gallery.theme; text: "PRIMARY"; marker: "→"; tone: "primary"; onClicked: gallery.armed = !gallery.armed }
                    Ui.AHButton { theme: gallery.theme; text: "SECONDARY"; marker: "·"; tone: "quiet" }
                    Ui.AHIconButton { theme: gallery.theme; glyph: "↗"; hint: "Context action" }
                }
                Ui.AHSegmented { theme: gallery.theme; values: ["steady", "open", "quiet"]; current: gallery.rhythm; onCurrentChanged: gallery.rhythm = current; Layout.fillWidth: true }
                Item { Layout.fillHeight: true }
                Text { text: "Tab / Shift+Tab  focus     Enter  invoke     Esc  exit"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: theme.line }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 22
                Text { text: "02 / STATE"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "ROOM TONE"; color: theme.ink; font.family: theme.displayFont; font.pixelSize: 16; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: gallery.theme; checked: gallery.night; onToggled: gallery.night = checked }
                }
                Ui.AHSlider { theme: gallery.theme; value: gallery.level; onMoved: gallery.level = value; Layout.fillWidth: true }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "SIGNAL"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11; Layout.fillWidth: true }
                    Text { text: Math.round(gallery.level * 100) + "%"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 19; font.bold: true }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "ACCENT STUDIES"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Ui.AHSwatch { theme: gallery.theme; sample: theme.coral; name: "coral"; selected: theme.accentName === "coral" }
                    Ui.AHSwatch { theme: gallery.theme; sample: theme.rose; name: "rose" }
                    Ui.AHSwatch { theme: gallery.theme; sample: theme.gold; name: "gold" }
                    Ui.AHSwatch { theme: gallery.theme; sample: theme.violet; name: "violet" }
                }
                Item { Layout.fillHeight: true }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 86
                    color: gallery.night ? theme.panelRaised : "transparent"
                    border.color: theme.line
                    border.width: 1
                    Text { anchors.left: parent.left; anchors.leftMargin: 16; anchors.top: parent.top; anchors.topMargin: 14; text: gallery.armed ? "ACTIVE STATE" : "MUTED STATE"; color: gallery.armed ? theme.accent : theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
                    Text { anchors.left: parent.left; anchors.leftMargin: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; text: gallery.rhythm.toUpperCase() + " / " + gallery.query.length + " FILTER"; color: theme.ink; font.family: theme.displayFont; font.pixelSize: 16; font.bold: true }
                    Rectangle { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; color: gallery.armed ? theme.accent : theme.line }
                }
            }
        }
    }

    Keys.onEscapePressed: { Qt.quit(); event.accepted = true }
}
