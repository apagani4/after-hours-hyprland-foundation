import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "./ui" as Ui

Item {
    id: shelf

    required property var shell
    required property var theme

    property var entries: []
    property string status: "CLIPHIST / NOT LOADED"
    property bool backendAvailable: false

    function reloadEntries() {
        if (!shell.clipboardScript || shell.clipboardScript.length === 0) {
            status = "OPTIONAL BACKEND NOT INSTALLED"
            return
        }
        listProcess.running = false
        listProcess.command = [shell.clipboardScript, "list"]
        listProcess.running = true
    }

    Component.onCompleted: reloadEntries()

    Process {
        id: listProcess
        running: false
        stdout: StdioCollector { id: listOutput }
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                backendAvailable = false
                status = "OPTIONAL BACKEND NOT INSTALLED"
                entries = []
                return
            }
            backendAvailable = true
            var raw = String(listOutput.text || "").trim()
            entries = raw.length > 0 ? raw.split("\n") : []
            status = entries.length > 0 ? entries.length + " LOCAL ENTRIES" : "LOCAL HISTORY EMPTY"
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Text { text: "CLIPBOARD"; color: theme.paper; font.family: theme.displayFont; font.pixelSize: 18; font.bold: true; Layout.fillWidth: true }
            Text { text: shelf.status; color: shelf.backendAvailable ? theme.accent : theme.muted; font.family: theme.numericFont; font.pixelSize: 9 }
        }
        Text {
            visible: !shelf.backendAvailable
            text: shell.preferences.clipboardHistoryEnabled
                  ? "History is enabled in the profile, but cliphist is not installed. No clipboard data is stored by After Hours."
                  : "History is opt-in. Enable it in STUDIO after installing cliphist if you want local text and image retention."
            color: theme.muted
            font.family: theme.bodyFont
            font.pixelSize: 11
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
        Rectangle {
            visible: !shelf.backendAvailable
            Layout.fillWidth: true
            Layout.preferredHeight: 92
            color: theme.panelRaised
            border.color: theme.line
            border.width: 1
            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 5
                Text { text: "CURRENT CLIPBOARD / NOT RETAINED"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 9; font.letterSpacing: 0.8 }
                Text {
                    width: parent.width
                    text: shell.clipboardPreviewAvailable && shell.clipboardPreview.length > 0
                          ? shell.clipboardPreview.replace(/[\r\n]+/g, " ") : "No readable text in the current selection"
                    color: theme.paper
                    font.family: theme.bodyFont
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }
        }
        ListView {
            visible: shelf.backendAvailable
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: shelf.entries
            delegate: Rectangle {
                required property string modelData
                required property int index
                width: ListView.view.width
                height: 42
                color: index === 0 ? theme.panelRaised : "transparent"
                border.color: index === 0 ? theme.accent : theme.line
                border.width: 1
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.right: copyButton.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: theme.paper
                    font.family: theme.bodyFont
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
                Ui.AHIconButton {
                    id: copyButton
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    theme: shelf.theme
                    glyph: "↗"
                    hint: "Copy this entry"
                    onClicked: {
                        Quickshell.execDetached([shelf.shell.clipboardScript, "copy-index", String(index + 1)])
                        shelf.status = "COPIED / ENTRY " + String(index + 1).padStart(2, "0")
                    }
                }
            }
            Text { visible: shelf.entries.length === 0; anchors.centerIn: parent; text: "LOCAL HISTORY EMPTY"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
        }
    }
}
