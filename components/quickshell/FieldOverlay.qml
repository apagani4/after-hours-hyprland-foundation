import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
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
    property int windowRefresh: 0
    property bool motionEnabled: !theme || theme.motionEnabled

    function comparable(value) {
        return String(value || "").toLowerCase().replace(/\.desktop$/, "").replace(/[^a-z0-9]/g, "")
    }

    function appIdFor(window) {
        var raw = window && window.lastIpcObject ? window.lastIpcObject : {}
        var wayland = window && window.wayland ? window.wayland : null
        return String(wayland && wayland.appId || raw.class || raw.initialClass || "")
    }

    function entryFor(value) {
        var id = String(value || "")
        if (!id) return null
        var entry = null
        try { entry = DesktopEntries.heuristicLookup(id) } catch (error) {}
        return entry
    }

    function contains(term, values) {
        if (!term) return true
        var haystack = ""
        for (var i = 0; i < values.length; ++i) haystack += " " + String(values[i] || "").toLowerCase()
        return haystack.indexOf(term) >= 0
    }

    property var actions: [
        { label: "Open terminal", detail: "Kitty in the current context", action: "terminal", iconName: "utilities-terminal", glyph: "⌁", keywords: "terminal kitty shell" },
        { label: "Open files", detail: "Browse with the configured file manager", action: "files", iconName: "system-file-manager", glyph: "□", keywords: "files folders dolphin file manager" },
        { label: "Open settings", detail: "Personalization Studio", action: "studio", iconName: "preferences-system", glyph: "⚙", keywords: "settings studio appearance preferences" },
        { label: "Open Atlas", detail: "See windows and workspaces", action: "atlas", iconName: "view-grid", glyph: "⌘", keywords: "atlas windows workspaces overview" },
        { label: "Open audio", detail: "Volume, microphone and media controls", action: "audio", iconName: "audio-volume-high", glyph: "◖", keywords: "audio volume microphone media sound" },
        { label: "Open Field Guide", detail: "Learn the everyday keyboard actions", action: "help", iconName: "help-contents", glyph: "?", keywords: "help shortcuts guide" }
    ]

    property var filteredResults: {
        var ignored = windowRefresh
        var term = overlay.search.toLowerCase().trim()
        var ranked = []
        var source = overlay.applications || []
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
                ranked.push({ kind: "application", app: app, label: app.name || app.id || "Application",
                              detail: app.genericName || app.id || "Desktop application",
                              iconName: String(app.icon || ""), glyph: "·", score: score + 20 })
            }
        }
        // Window titles can contain private document names. Keep them out of
        // the initial result set; a deliberate search term is the discovery
        // gesture that reveals and focuses a matching live window.
        if (term.length > 0) {
            var workspaces = Hyprland.workspaces.values
            for (var w = 0; w < workspaces.length; ++w) {
                var windows = workspaces[w] && workspaces[w].toplevels ? workspaces[w].toplevels.values : []
                for (var n = 0; n < windows.length; ++n) {
                    var window = windows[n]
                    var appId = appIdFor(window)
                    var entry = entryFor(appId)
                    var appLabel = entry && entry.name ? String(entry.name) : appId || "Application"
                    var title = String(window.title || "Untitled window")
                    if (!contains(term, [title, appLabel, appId])) continue
                    ranked.push({ kind: "window", window: window, label: title,
                                  detail: appLabel + "  ·  workspace " + String(workspaces[w].id),
                                  iconName: entry && entry.icon ? String(entry.icon) : appId,
                                  glyph: "▣", score: 48 + (window.activated ? 12 : 0) })
                }
            }
        }
        for (var a = 0; a < actions.length; ++a) {
            var candidate = actions[a]
            if (contains(term, [candidate.label, candidate.detail, candidate.keywords]))
                ranked.push({ kind: "action", action: candidate.action, label: candidate.label,
                              detail: candidate.detail, iconName: candidate.iconName,
                              glyph: candidate.glyph, score: term ? 34 : 2 })
        }
        ranked.sort(function(a, b) {
            if (a.score !== b.score) return b.score - a.score
            return String(a.label).localeCompare(String(b.label))
        })
        return ranked.slice(0, 16)
    }

    function launchSelected() {
        if (filteredResults.length === 0 || selectedIndex >= filteredResults.length) return
        var result = filteredResults[selectedIndex]
        if (result.kind === "application" && result.app) result.app.execute()
        else if (result.kind === "window" && result.window) shell.activateWindow(result.window)
        else if (result.kind === "action") runAction(result.action)
        shell.closeOverlays()
    }

    function runAction(action) {
        if (action === "terminal") shell.openTerminal()
        else if (action === "files") shell.openFileManager()
        else if (action === "studio") shell.toggleStudio()
        else if (action === "atlas") shell.toggleAtlas()
        else if (action === "audio") shell.toggleControl()
        else if (action === "help") shell.toggleHelp()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            var changes = ["openwindow", "closewindow", "movewindow", "movewindowv2",
                           "workspace", "workspacev2", "activewindow", "activewindowv2",
                           "focusedmon"]
            if (changes.indexOf(event.name) >= 0) windowRefresh += 1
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
        height: Math.min(950, parent.height - 86)
        Behavior on opacity { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration * 0.8; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: overlay.motionEnabled; NumberAnimation { duration: theme.motionDuration; easing.type: Easing.OutCubic } }

        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; color: theme.accent; radius: 2 }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            anchors.leftMargin: 30
            spacing: 10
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
                Keys.onDownPressed: function(event) { overlay.selectedIndex = Math.min(overlay.selectedIndex + 1, overlay.filteredResults.length - 1); event.accepted = true }
                Keys.onUpPressed: function(event) { overlay.selectedIndex = Math.max(overlay.selectedIndex - 1, 0); event.accepted = true }
                Keys.onReturnPressed: function(event) { overlay.launchSelected(); event.accepted = true }
                Component.onCompleted: forceActiveFocus()
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: "APPLICATIONS · WINDOWS · ACTIONS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; Layout.fillWidth: true }
                Text { text: overlay.filteredResults.length + " RESULTS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
            }
            ListView {
                id: results
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: overlay.filteredResults
                currentIndex: overlay.selectedIndex
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 44
                    radius: 5
                    color: index === overlay.selectedIndex ? theme.panelRaised : "transparent"
                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: index === overlay.selectedIndex ? 4 : 1; color: theme.accent; radius: 2 }
                    Ui.AHIcon {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        theme: overlay.theme
                        application: modelData.kind !== "action"
                        label: modelData.label || "Action"
                        iconName: String(modelData.iconName || "")
                        fallbackIcon: "application-x-executable"
                        fallbackGlyph: modelData.glyph || "·"
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 64
                        anchors.right: parent.right
                        anchors.rightMargin: 170
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: theme.ink
                        font.family: "Noto Sans"
                        font.pixelSize: 15
                        elide: Text.ElideRight
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.detail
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
                        onClicked: overlay.launchSelected()
                    }
                }
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Beginning)
            }
            Text { text: "↑ ↓  MOVE     ENTER  OPEN / FOCUS     click a result"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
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
