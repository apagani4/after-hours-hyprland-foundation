import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "./ui" as Ui

Item {
    id: atlas

    required property var shell
    required property var theme

    property bool motionEnabled: theme.motionEnabled
    property int selectedWorkspace: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    property int selectedWindowIndex: 0
    property string windowSearch: ""
    property var draggingWindow: null
    property string dragTargetId: ""
    property point dragPoint: Qt.point(0, 0)
    property bool dragging: false

    property var normalWorkspaceValues: {
        var source = Hyprland.workspaces.values
        var result = []
        for (var i = 0; i < source.length; ++i) {
            if (source[i].id >= 0) result.push(source[i])
        }
        result.sort(function(a, b) { return a.id - b.id })
        return result
    }
    property var currentWorkspace: {
        var source = normalWorkspaceValues
        for (var i = 0; i < source.length; ++i)
            if (source[i].id === atlas.selectedWorkspace) return source[i]
        return Hyprland.focusedWorkspace
    }
    property var currentMonitor: currentWorkspace && currentWorkspace.monitor
        ? currentWorkspace.monitor : Hyprland.focusedMonitor
    function windowsForWorkspace(workspace) {
        return workspace && workspace.toplevels ? workspace.toplevels.values : []
    }

    function appIdFor(window) {
        var raw = window && window.lastIpcObject ? window.lastIpcObject : {}
        var wayland = window && window.wayland ? window.wayland : null
        return String(wayland && wayland.appId || raw.class || raw.initialClass || "")
    }

    function entryFor(window) {
        var id = appIdFor(window)
        if (!id) return null
        var entry = null
        try { entry = DesktopEntries.heuristicLookup(id) } catch (error) {}
        return entry
    }

    function appLabelFor(window) {
        var entry = entryFor(window)
        return entry && entry.name ? String(entry.name) : appIdFor(window) || "Application"
    }
    property var currentWindows: {
        var workspace = atlas.currentWorkspace
        var source = atlas.windowsForWorkspace(workspace)
        var term = atlas.windowSearch.toLowerCase().trim()
        if (!term) return source
        var result = []
        for (var i = 0; i < source.length; ++i) {
            var title = String(source[i].title || "").toLowerCase()
            var app = atlas.appIdFor(source[i]).toLowerCase()
            if (title.indexOf(term) >= 0 || app.indexOf(term) >= 0) result.push(source[i])
        }
        return result
    }
    property bool previewAllowed: shell.preferences.atlasPreviews

    focus: true

    function close() { shell.closeOverlays() }

    function activateWorkspace(workspace) {
        if (!workspace || !workspace.activate) return
        workspace.activate()
        selectedWorkspace = workspace.id
        selectedWindowIndex = 0
    }

    function activateWindow(toplevel) {
        if (!toplevel) return
        var address = String(toplevel.address || "")
        if (!/^0x[0-9a-fA-F]+$/.test(address)) return
        if (toplevel.activate) toplevel.activate()
        shell.closeOverlays()
    }

    function workspaceIndex() {
        for (var i = 0; i < normalWorkspaceValues.length; ++i)
            if (normalWorkspaceValues[i].id === selectedWorkspace) return i
        return 0
    }

    function selectWorkspace(delta) {
        var values = normalWorkspaceValues
        if (values.length === 0) return
        var next = Math.max(0, Math.min(values.length - 1, workspaceIndex() + delta))
        activateWorkspace(values[next])
    }

    function selectWindow(delta) {
        var values = currentWindows
        if (values.length === 0) return
        selectedWindowIndex = Math.max(0, Math.min(values.length - 1, selectedWindowIndex + delta))
    }

    function activateSelectedWindow() {
        var values = currentWindows
        if (values.length > 0 && selectedWindowIndex < values.length)
            activateWindow(values[selectedWindowIndex])
    }

    function geometryFor(toplevel) {
        var raw = toplevel && toplevel.lastIpcObject ? toplevel.lastIpcObject : {}
        var at = raw.at || raw.position || []
        var size = raw.size || []
        var monitor = atlas.currentMonitor
        var monitorX = monitor ? Number(monitor.x) : 0
        var monitorY = monitor ? Number(monitor.y) : 0
        var width = Number(size.length > 0 ? size[0] : 0)
        var height = Number(size.length > 1 ? size[1] : 0)
        var x = Number(at.length > 0 ? at[0] : 0) - monitorX
        var y = Number(at.length > 1 ? at[1] : 0) - monitorY
        return {
            valid: width > 0 && height > 0,
            x: x,
            y: y,
            width: width,
            height: height,
            floating: !!raw.floating,
            fullscreen: Number(raw.fullscreen || 0) > 0,
            address: String(raw.address || toplevel.address || "")
        }
    }

    function workspaceAtPoint(point) {
        var origin = workspaceRail.mapToItem(atlas, 0, 0)
        var localY = point.y - origin.y + workspaceRail.contentY
        var stride = 66
        var index = Math.floor(localY / stride)
        var within = localY - index * stride
        var values = normalWorkspaceValues
        if (index < 0 || index >= values.length || within < 0 || within > 58) return ""
        return String(values[index].id)
    }

    function beginWindowDrag(toplevel, point) {
        draggingWindow = toplevel
        dragPoint = point
        dragging = false
        dragTargetId = ""
    }

    function updateWindowDrag(point) {
        if (!draggingWindow) return
        dragPoint = point
        dragging = true
        dragTargetId = workspaceAtPoint(point)
    }

    function endWindowDrag() {
        if (dragging && draggingWindow && dragTargetId.length > 0) {
            var target = Number(dragTargetId)
            var current = draggingWindow.workspace ? draggingWindow.workspace.id : -1
            if (target > 0 && target !== current) shell.moveWindowToWorkspace(draggingWindow, target)
        }
        draggingWindow = null
        dragging = false
        dragTargetId = ""
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
            atlas.close()
        } else if (event.key === Qt.Key_Up) {
            atlas.selectWorkspace(-1)
        } else if (event.key === Qt.Key_Down) {
            atlas.selectWorkspace(1)
        } else if (event.key === Qt.Key_Left) {
            atlas.selectWindow(-1)
        } else if (event.key === Qt.Key_Right) {
            atlas.selectWindow(1)
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            atlas.activateSelectedWindow()
        } else {
            return
        }
        event.accepted = true
    }

    Component.onCompleted: {
        forceActiveFocus()
        // Workspace membership is one of the Hyprland fields that can be
        // invalidated without a complete object update. Refresh once when
        // Atlas is created instead of polling while it is open.
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
    }

    // Refresh only on compositor events that can change the spatial model.
    // This keeps geometry reactive without introducing a polling timer.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            var name = event.name
            var changes = ["openwindow", "closewindow", "movewindow", "movewindowv2",
                           "changefloatingmode", "fullscreen", "workspace", "workspacev2",
                           "activewindow", "activewindowv2"]
            if (changes.indexOf(name) >= 0) {
                Hyprland.refreshWorkspaces()
                Hyprland.refreshToplevels()
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        // Atlas is an intentional change of plane. Keeping this surface
        // opaque prevents application content behind it from becoming
        // readable while the user is navigating the overview.
        color: theme.plum
    }
    Rectangle { anchors.fill: parent; color: "transparent"; border.color: theme.line; border.width: 1 }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 34
        spacing: 18

        RowLayout {
            Layout.fillWidth: true
            spacing: 18
            Text {
                text: "ATLAS"
                color: theme.ink
                font.family: theme.displayFont
                font.pixelSize: 30
                font.bold: true
                font.letterSpacing: 4
            }
            Text {
                text: "SPATIAL DESK / " + (currentMonitor ? currentMonitor.name : "FIELD")
                color: theme.accent
                font.family: theme.numericFont
                font.pixelSize: 10
                font.letterSpacing: 1
                Layout.fillWidth: true
            }
            Ui.AHSearchField {
                id: windowSearchField
                theme: atlas.theme
                Layout.preferredWidth: 250
                placeholderText: "Search open windows"
                onTextChanged: { atlas.windowSearch = text; atlas.selectedWindowIndex = 0 }
            }
            Text {
                text: previewAllowed ? "PREVIEW / ON" : "GEOMETRY / ONLY"
                color: previewAllowed ? theme.glow : theme.muted
                font.family: theme.numericFont
                font.pixelSize: 10
            }
            Ui.AHIconButton { theme: atlas.theme; glyph: "×"; hint: "Close atlas"; onClicked: atlas.close() }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 24

            ColumnLayout {
                Layout.preferredWidth: 188
                Layout.fillHeight: true
                spacing: 10

                Text { text: "WORKSPACES / DROP TARGETS"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 0.8 }
                ListView {
                    id: workspaceRail
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: atlas.normalWorkspaceValues
                    delegate: Item {
                        required property var modelData
                        width: workspaceRail.width
                        height: 50
                        property bool selected: modelData.id === atlas.selectedWorkspace
                        property bool dropTarget: atlas.dragging && atlas.dragTargetId === String(modelData.id)
                        Rectangle {
                            anchors.fill: parent
                            color: parent.dropTarget ? Qt.rgba(0.98, 0.86, 0.61, 0.14) : "transparent"
                            border.color: parent.dropTarget ? theme.glow
                                         : parent.selected ? theme.accent : theme.line
                            border.width: parent.dropTarget || parent.selected ? 1 : 0
                        }
                        Rectangle {
                            width: 3
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            color: parent.dropTarget ? theme.glow
                                 : parent.selected ? theme.accent : theme.accentAlt
                            opacity: parent.selected || parent.dropTarget ? 1 : 0.55
                        }
                        Text {
                            x: 12; y: 7
                            text: String(modelData.id).padStart(2, "0")
                            color: parent.selected ? theme.ink : theme.muted
                            font.family: theme.numericFont
                            font.pixelSize: 17
                            font.bold: parent.selected
                        }
                        Text {
                            x: 58; y: 7
                            text: atlas.windowsForWorkspace(modelData).length > 0 ? "OCCUPIED" : "EMPTY"
                            color: parent.selected ? theme.ink : theme.muted
                            font.family: theme.numericFont
                            font.pixelSize: 9
                            font.bold: parent.selected
                            elide: Text.ElideRight
                            width: parent.width - 66
                        }
                        Text {
                            x: 58; y: 26
                            text: atlas.windowsForWorkspace(modelData).length + " WINDOW" + (atlas.windowsForWorkspace(modelData).length === 1 ? "" : "S")
                            color: theme.muted
                            font.family: theme.numericFont
                            font.pixelSize: 9
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: atlas.activateWorkspace(modelData)
                        }
                    }
                }
                Text {
                    text: atlas.dragging ? "Release over a workspace to move the window."
                                         : "↑ ↓ fields  ·  ← → windows\nDrag a window card onto this rail."
                    color: atlas.dragging ? theme.glow : theme.muted
                    font.family: theme.bodyFont
                    font.pixelSize: 11
                    lineHeight: 1.15
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: theme.line }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "FIELD " + String(atlas.selectedWorkspace).padStart(2, "0")
                        color: theme.ink
                        font.family: theme.displayFont
                        font.pixelSize: 24
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Text {
                        text: currentWorkspace && currentWorkspace.toplevels
                            ? atlas.windowsForWorkspace(currentWorkspace).length + " OPEN WINDOWS" : "OPEN FIELD"
                        color: theme.muted
                        font.family: theme.numericFont
                        font.pixelSize: 10
                    }
                }
                Text {
                    text: currentMonitor ? currentMonitor.width + " × " + currentMonitor.height + "  /  scale " + currentMonitor.scale.toFixed(2) : "No monitor geometry"
                    color: theme.muted
                    font.family: theme.numericFont
                    font.pixelSize: 10
                }
                Rectangle { Layout.fillWidth: true; height: 3; color: theme.accent }

                Item {
                    id: spatialBoard
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    property real monitorWidth: currentMonitor ? currentMonitor.width : 1920
                    property real monitorHeight: currentMonitor ? currentMonitor.height : 1080
                    property real boardScale: Math.min(width / Math.max(1, monitorWidth), height / Math.max(1, monitorHeight))
                    property real boardWidth: monitorWidth * boardScale
                    property real boardHeight: monitorHeight * boardScale
                    property real boardLeft: (width - boardWidth) / 2
                    property real boardTop: (height - boardHeight) / 2

                    Rectangle {
                        x: spatialBoard.boardLeft
                        y: spatialBoard.boardTop
                        width: spatialBoard.boardWidth
                        height: spatialBoard.boardHeight
                        color: Qt.rgba(0.05, 0.035, 0.08, 0.82)
                        border.color: theme.line
                        border.width: 1
                    }
                    Repeater {
                        model: 6
                        delegate: Rectangle {
                            required property int index
                            x: spatialBoard.boardLeft + index * spatialBoard.boardWidth / 5
                            y: spatialBoard.boardTop
                            width: 1
                            height: spatialBoard.boardHeight
                            color: theme.line
                            opacity: 0.18
                        }
                    }
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            x: spatialBoard.boardLeft
                            y: spatialBoard.boardTop + index * spatialBoard.boardHeight / 3
                            width: spatialBoard.boardWidth
                            height: 1
                            color: theme.line
                            opacity: 0.18
                        }
                    }
                    Repeater {
                        model: atlas.currentWindows
                        delegate: Item {
                            id: windowNode
                            required property var modelData
                            required property int index
                            property var geometry: atlas.geometryFor(modelData)
                            property bool keyboardSelected: index === atlas.selectedWindowIndex
                            property bool pointerSelected: atlas.draggingWindow === modelData
                            x: spatialBoard.boardLeft + geometry.x * spatialBoard.boardScale
                            y: spatialBoard.boardTop + geometry.y * spatialBoard.boardScale
                            width: Math.max(150, geometry.width * spatialBoard.boardScale)
                            height: Math.max(88, Math.min(geometry.height * spatialBoard.boardScale, spatialBoard.boardHeight - 12))
                            visible: geometry.valid
                            z: modelData.activated || keyboardSelected ? 3 : 2

                            Rectangle {
                                anchors.fill: parent
                                color: modelData.activated ? Qt.rgba(0.52, 0.33, 0.72, 0.88)
                                     : pointerSelected ? Qt.rgba(0.98, 0.58, 0.42, 0.28)
                                     : Qt.rgba(0.10, 0.07, 0.15, 0.78)
                                border.color: modelData.activated || keyboardSelected ? theme.accent : geometry.floating ? theme.glow : theme.line
                                border.width: modelData.activated || keyboardSelected || pointerSelected ? 2 : 1
                            }
                            ScreencopyView {
                                anchors.fill: parent
                                anchors.margins: 2
                                visible: atlas.previewAllowed && !!modelData.wayland && hasContent
                                // ScreencopyView consumes the Wayland Toplevel
                                // bridge, not the Hyprland metadata handle.
                                captureSource: atlas.previewAllowed && modelData.wayland ? modelData.wayland : null
                                live: false
                                opacity: keyboardSelected ? 0.52 : 0.34
                            }
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: 5
                                color: modelData.activated ? theme.accent : geometry.floating ? theme.glow : theme.accentAlt
                            }
                            Ui.AHIcon {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 28
                                height: 28
                                theme: atlas.theme
                                application: true
                                label: atlas.appLabelFor(modelData)
                                iconName: {
                                    var entry = atlas.entryFor(modelData)
                                    return entry && entry.icon ? String(entry.icon) : atlas.appIdFor(modelData)
                                }
                                fallbackIcon: "application-x-executable"
                            }
                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 58
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3
                                Text {
                                text: atlas.appLabelFor(modelData).toUpperCase()
                                    color: theme.accent
                                    font.family: theme.numericFont
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            Text {
                                text: modelData.title || "Untitled window"
                                color: theme.ink
                                font.family: theme.displayFont
                                font.pixelSize: Math.max(11, Math.min(17, parent.width / 22))
                                font.bold: true
                                elide: Text.ElideRight
                                width: parent.width
                                }
                                Text {
                                    text: (geometry.floating ? "FLOATING" : geometry.fullscreen ? "FULLSCREEN" : "TILED")
                                          + "  ·  " + Math.round(geometry.width) + " × " + Math.round(geometry.height)
                                    color: theme.muted
                                    font.family: theme.numericFont
                                    font.pixelSize: 9
                                }
                            }
                            MouseArea {
                                id: windowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                property bool moved: false
                                property real pressX: 0
                                property real pressY: 0
                                onPressed: function(mouse) {
                                    moved = false
                                    pressX = mouse.x
                                    pressY = mouse.y
                                    atlas.selectedWindowIndex = index
                                    atlas.beginWindowDrag(modelData, mapToItem(atlas, mouse.x, mouse.y))
                                }
                                onPositionChanged: function(mouse) {
                                    var dx = mouse.x - pressX
                                    var dy = mouse.y - pressY
                                    if (dx * dx + dy * dy > 100) moved = true
                                    if (moved) atlas.updateWindowDrag(mapToItem(atlas, mouse.x, mouse.y))
                                }
                                onReleased: function(mouse) { if (moved) atlas.endWindowDrag() }
                                onClicked: function(mouse) { if (!moved) atlas.activateWindow(modelData) }
                            }
                        }
                    }
                    Text {
                        visible: atlas.currentWindows.length === 0
                        anchors.centerIn: parent
                        text: atlas.windowSearch.length > 0 ? "No matching windows in this field" : "OPEN FIELD"
                        color: theme.muted
                        font.family: theme.displayFont
                        font.pixelSize: 20
                        font.letterSpacing: 2
                    }
                    Text {
                        visible: atlas.currentWindows.length > 0 && atlas.currentWindows.some(function(window) { return !atlas.geometryFor(window).valid })
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        text: "Some window geometry is not available from the compositor"
                        color: theme.glow
                        font.family: theme.numericFont
                        font.pixelSize: 9
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: atlas.dragging ? "MOVE WINDOW  /  DROP ON A FIELD"
                            : (previewAllowed ? "ONE STILL FRAME  /  MEMORY ONLY"
                                               : "NO WINDOW PIXELS  /  GEOMETRY ONLY")
                        color: atlas.dragging ? theme.glow : theme.muted
                        font.family: theme.numericFont
                        font.pixelSize: 10
                        Layout.fillWidth: true
                    }
                    Ui.AHButton { theme: atlas.theme; text: "RETURN"; marker: "↩"; onClicked: atlas.close() }
                }
            }
        }
    }
}
