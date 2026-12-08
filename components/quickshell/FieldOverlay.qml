import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "./ui" as Ui
import "./" as Local

Item {
    id: overlay
    required property var shell
    required property var theme
    required property var applications
    property string search: ""
    property int selectedIndex: 0
    property bool motionEnabled: !theme || theme.motionEnabled

    property var filteredApplications: {
        var source = overlay.applications || []
        var term = overlay.search.toLowerCase().trim()
        var ranked = []
        for (var i = 0; i < source.length; ++i) {
            var app = source[i]
            var name = (app.name || "").toLowerCase()
            var generic = (app.genericName || "").toLowerCase()
            var rawKeywords = app.keywords || ""
            var keywords = (rawKeywords instanceof Array ? rawKeywords.join(" ") : String(rawKeywords)).toLowerCase()
            var haystack = name + " " + generic + " " + keywords
            if (!term || haystack.indexOf(term) >= 0) {
                var score = 0
                if (term && name.indexOf(term) === 0) score += 30
                else if (term && name.indexOf(term) >= 0) score += 20
                else if (term && generic.indexOf(term) >= 0) score += 10
                ranked.push({ app: app, score: score })
            }
        }
        ranked.sort(function(a, b) {
            if (a.score !== b.score) return b.score - a.score
            return (a.app.name || "").localeCompare(b.app.name || "")
        })
        var out = []
        for (var j = 0; j < ranked.length && out.length < 14; ++j) out.push(ranked[j].app)
        return out
    }

    function launchSelected() {
        if (filteredApplications.length > 0 && selectedIndex < filteredApplications.length) {
            filteredApplications[selectedIndex].execute()
            shell.closeOverlays()
        }
    }

    focus: shell.launcherOpen || shell.controlOpen
    Keys.onEscapePressed: function(event) { shell.closeOverlays(); event.accepted = true }
    MouseArea { anchors.fill: parent; onClicked: overlay.shell.closeOverlays() }

    Rectangle {
        anchors.fill: parent
        visible: shell.launcherOpen || shell.controlOpen
        color: theme.plum
        // This is a privacy veil as well as a visual transition surface. Keep
        // it opaque so private application content cannot remain legible under
        // INDEX or MIX.
        opacity: 1.0
        MouseArea { anchors.fill: parent; onClicked: overlay.shell.closeOverlays() }
    }

    Rectangle {
        id: launcher
        visible: shell.launcherOpen
        opacity: shell.launcherOpen ? 1 : 0
        scale: shell.launcherOpen ? 1 : 0.985
        color: theme.panel
        radius: 9
        border.color: theme.line
        border.width: 1
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 76
        anchors.leftMargin: 48
        width: Math.min(780, parent.width - 96)
        height: Math.min(700, parent.height - 98)
        Behavior on opacity { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration * 0.8; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration; easing.type: Easing.OutCubic } }

        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; color: theme.accent; radius: 2 }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            anchors.leftMargin: 34
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                Text { text: "INDEX"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 20; font.bold: true; Layout.fillWidth: true }
                Text { text: "ESC  CLOSE"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
            }
            Text { text: "Search by name, description, or keyword."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 13 }
            Ui.AHSearchField {
                id: search
                theme: overlay.theme
                Layout.fillWidth: true
                placeholderText: "Search applications"
                onTextChanged: { overlay.search = text; overlay.selectedIndex = 0 }
                Keys.onDownPressed: function(event) { overlay.selectedIndex = Math.min(overlay.selectedIndex + 1, overlay.filteredApplications.length - 1); event.accepted = true }
                Keys.onUpPressed: function(event) { overlay.selectedIndex = Math.max(overlay.selectedIndex - 1, 0); event.accepted = true }
                Keys.onReturnPressed: function(event) { overlay.launchSelected(); event.accepted = true }
                Component.onCompleted: forceActiveFocus()
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "APPLICATIONS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; Layout.fillWidth: true }
                Text { text: overlay.filteredApplications.length + " RESULTS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
            }
            ListView {
                id: results
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: overlay.filteredApplications
                currentIndex: overlay.selectedIndex
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    property string iconSource: modelData.icon && Quickshell.hasThemeIcon(modelData.icon)
                        ? Quickshell.iconPath(modelData.icon) : ""
                    width: ListView.view.width
                    height: 58
                    radius: 5
                    color: index === overlay.selectedIndex ? theme.panelRaised : "transparent"
                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: index === overlay.selectedIndex ? 4 : 1; color: theme.accent; radius: 2 }
                    IconImage {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        source: parent.iconSource
                        visible: parent.iconSource.length > 0
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: "·"
                        color: theme.accent
                        font.family: "Noto Sans"
                        font.pixelSize: 26
                        visible: parent.iconSource.length === 0
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 64
                        anchors.right: parent.right
                        anchors.rightMargin: 170
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name
                        color: theme.ink
                        font.family: "Noto Sans"
                        font.pixelSize: 15
                        elide: Text.ElideRight
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.genericName || modelData.id
                        color: theme.muted
                        font.family: "Noto Sans"
                        font.pixelSize: 11
                        elide: Text.ElideLeft
                        width: 145
                        horizontalAlignment: Text.AlignRight
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: overlay.selectedIndex = index
                        onClicked: { modelData.execute(); overlay.shell.closeOverlays() }
                    }
                }
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Beginning)
            }
            Text { text: "↑ ↓  MOVE     ENTER  OPEN"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
        }
    }

    Local.MixSurface {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 70
        anchors.rightMargin: 28
        width: Math.min(700, parent.width - 56)
        height: Math.min(780, parent.height - 86)
        visible: shell.controlOpen
        opacity: shell.controlOpen ? 1 : 0
        scale: shell.controlOpen ? 1 : 0.985
        shell: overlay.shell
        theme: overlay.theme
        Behavior on opacity { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration * 0.8; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration; easing.type: Easing.OutCubic } }
    }
}
