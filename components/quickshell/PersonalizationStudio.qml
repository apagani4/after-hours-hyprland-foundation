import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "./ui" as Ui

Item {
    id: studio

    required property var shell
    required property var theme
    required property var preferences

    property int page: 0
    property string draftPalette: "after-hours"
    property string draftAccent: "coral"
    property real draftSurfaceOpacity: 0.92
    property string draftDensity: "compact"
    property int draftBarHeight: 58
    property string draftBarPosition: "top"
    property bool draftMotion: true
    property real draftMotionScale: 1.0
    property bool draftReducedMotion: false
    property string draftBackgroundSet: "pigment-room"
    property string draftBackgroundLeft: ""
    property string draftBackgroundRight: ""
    property bool draftShowMedia: true
    property bool draftShowNetwork: true
    property bool draftShowClock: true
    property bool draftShowWorkspaces: true
    property bool draftContextualDesk: true
    property bool draftContextualMedia: true
    property bool draftCanvasEnabled: true
    property string draftCanvasLayout: "orbit"
    property bool draftDockEnabled: true
    property string draftDockMode: "persistent"
    property bool draftDockShowOpenWindows: true
    property var draftDockFavorites: []
    property bool draftAtlasPreviews: false
    property bool draftListeningRoom: true
    property bool draftVisualizer: true
    property bool draftAudioAnalysis: true
    property bool draftColorResponse: false
    property string draftVisualizerStyle: "ribbons"
    property bool draftOsdEnabled: true
    property bool draftClipboardHistory: false
    property bool draftCaptureOcr: true
    property bool draftLockOnIdle: true
    property int draftIdleLockSeconds: 900
    property bool draftScreenOffOnIdle: true
    property int draftScreenOffSeconds: 1200
    property bool draftLockBeforeSuspend: true
    property string draftApplicationTheme: "dark"

    focus: true

    function resetDraft() {
        draftPalette = preferences.palette
        draftAccent = preferences.accentName
        draftSurfaceOpacity = preferences.surfaceOpacity
        draftDensity = preferences.density
        draftBarHeight = preferences.barHeight
        draftBarPosition = preferences.barPosition
        draftMotion = preferences.motion
        draftMotionScale = preferences.motionScale
        draftReducedMotion = preferences.reducedMotion
        draftBackgroundSet = preferences.backgroundSet
        draftBackgroundLeft = preferences.backgroundLeft
        draftBackgroundRight = preferences.backgroundRight
        draftShowMedia = preferences.showMedia
        draftShowNetwork = preferences.showNetwork
        draftShowClock = preferences.showClock
        draftShowWorkspaces = preferences.showWorkspaces
        draftContextualDesk = preferences.contextualDesk
        draftContextualMedia = preferences.contextualMedia
        draftCanvasEnabled = preferences.canvasEnabled
        draftCanvasLayout = preferences.canvasLayout
        draftDockEnabled = preferences.dockEnabled
        draftDockMode = preferences.dockMode
        draftDockShowOpenWindows = preferences.dockShowOpenWindows
        draftDockFavorites = (preferences.dockFavorites || []).slice()
        draftAtlasPreviews = preferences.atlasPreviews
        draftListeningRoom = preferences.listeningRoom
        draftVisualizer = preferences.visualizerEnabled
        draftAudioAnalysis = preferences.audioAnalysisEnabled
        draftColorResponse = preferences.colorResponseEnabled
        draftVisualizerStyle = preferences.visualizerStyle
        draftOsdEnabled = preferences.osdEnabled
        draftClipboardHistory = preferences.clipboardHistoryEnabled
        draftCaptureOcr = preferences.captureOcrEnabled
        draftLockOnIdle = preferences.lockOnIdleEnabled
        draftIdleLockSeconds = preferences.idleLockSeconds
        draftScreenOffOnIdle = preferences.screenOffOnIdleEnabled
        draftScreenOffSeconds = preferences.screenOffSeconds
        draftLockBeforeSuspend = preferences.lockBeforeSuspendEnabled
        draftApplicationTheme = preferences.applicationTheme
    }

    function chooseDensity(value) {
        draftDensity = value
        draftBarHeight = value === "open" ? 66 : value === "balanced" ? 62 : 58
    }

    function toggleFavorite(id, enabled) {
        var next = (draftDockFavorites || []).slice()
        var index = next.indexOf(id)
        if (enabled && index < 0 && next.length < 8) next.push(id)
        if (!enabled && index >= 0) next.splice(index, 1)
        draftDockFavorites = next
    }

    property var dockCandidates: {
        var values = shell.applications || []
        var result = []
        for (var i = 0; i < values.length && result.length < 24; ++i) {
            if (!values[i] || values[i].noDisplay || !values[i].id) continue
            result.push(values[i])
        }
        return result
    }

    function draftSource(side) {
        var source = draftBackgroundSet === "custom"
            ? (side === "left" ? draftBackgroundLeft : draftBackgroundRight)
            : preferences.assetRoot + "/" + draftBackgroundSet + "-" + side + ".png"
        if (!source || source.length === 0) return ""
        return source.indexOf("://") >= 0 ? source : "file://" + source
    }

    function atmosphereNote() {
        if (draftBackgroundSet === "pigment-room") return "Pigment / warm paper / split horizon"
        if (draftBackgroundSet === "nocturne-field") return "Nocturne / violet dusk / open interval"
        if (draftBackgroundSet === "nocturne-litho") return "Litho / ink grain / coral trace"
        return "Local pair / retained on this machine"
    }

    function atmosphereSwatches() {
        if (draftBackgroundSet === "pigment-room") return ["#191224", "#8355BA", "#FF956C", "#F9DB9B"]
        if (draftBackgroundSet === "nocturne-field") return ["#120E1D", "#37234F", "#D75B9E", "#F5EBF2"]
        if (draftBackgroundSet === "nocturne-litho") return ["#21191F", "#6E426C", "#FF956C", "#FFF1E4"]
        return ["#191224", "#37234F", "#8355BA", "#F5EBF2"]
    }

    function applyDraft() {
        preferences.applyPatch({
            appearance: {
                palette: draftPalette,
                accent: draftAccent,
                surfaceOpacity: draftSurfaceOpacity,
                density: draftDensity,
                barHeight: draftBarHeight,
                barPosition: draftBarPosition,
                motion: draftMotion,
                motionScale: draftMotionScale,
                reducedMotion: draftReducedMotion
            },
            background: { set: draftBackgroundSet },
            components: {
                showMedia: draftShowMedia,
                showNetwork: draftShowNetwork,
                showClock: draftShowClock,
                showWorkspaces: draftShowWorkspaces
            },
            desktop: {
                contextualDesk: draftContextualDesk,
                contextualMedia: draftContextualMedia,
                canvasEnabled: draftCanvasEnabled,
                canvasLayout: draftCanvasLayout,
                dockEnabled: draftDockEnabled,
                dockMode: draftDockEnabled ? draftDockMode : "disabled",
                dockAutoHide: draftDockEnabled && draftDockMode === "auto-hide",
                dockShowOpenWindows: draftDockShowOpenWindows,
                dockFavorites: draftDockFavorites
            },
            atlas: {
                previews: draftAtlasPreviews
            },
            media: {
                listeningRoom: draftListeningRoom,
                visualizer: draftVisualizer,
                audioAnalysis: draftAudioAnalysis,
                colorResponse: draftColorResponse,
                visualizerStyle: draftVisualizerStyle
            },
            tools: {
                osd: draftOsdEnabled,
                clipboardHistory: draftClipboardHistory,
                captureOcr: draftCaptureOcr
            },
            session: {
                lockOnIdle: draftLockOnIdle,
                idleLockSeconds: draftIdleLockSeconds,
                screenOffOnIdle: draftScreenOffOnIdle,
                screenOffSeconds: draftScreenOffSeconds,
                lockBeforeSuspend: draftLockBeforeSuspend
            },
            integration: {
                applicationTheme: draftApplicationTheme
            },
            hardware: {
                backgroundLeft: draftBackgroundLeft,
                backgroundRight: draftBackgroundRight
            }
        })
        shell.applyBackgrounds()
    }

    function cancelDraft() {
        resetDraft()
        shell.closeOverlays()
    }

    property bool dirty: draftPalette !== preferences.palette
        || draftAccent !== preferences.accentName
        || Math.abs(draftSurfaceOpacity - preferences.surfaceOpacity) > 0.001
        || draftDensity !== preferences.density
        || draftBarHeight !== preferences.barHeight
        || draftBarPosition !== preferences.barPosition
        || draftMotion !== preferences.motion
        || Math.abs(draftMotionScale - preferences.motionScale) > 0.001
        || draftReducedMotion !== preferences.reducedMotion
        || draftBackgroundSet !== preferences.backgroundSet
        || draftBackgroundLeft !== preferences.backgroundLeft
        || draftBackgroundRight !== preferences.backgroundRight
        || draftShowMedia !== preferences.showMedia
        || draftShowNetwork !== preferences.showNetwork
        || draftShowClock !== preferences.showClock
        || draftShowWorkspaces !== preferences.showWorkspaces
        || draftContextualDesk !== preferences.contextualDesk
        || draftContextualMedia !== preferences.contextualMedia
        || draftCanvasEnabled !== preferences.canvasEnabled
        || draftCanvasLayout !== preferences.canvasLayout
        || draftDockEnabled !== preferences.dockEnabled
        || draftDockMode !== preferences.dockMode
        || draftDockShowOpenWindows !== preferences.dockShowOpenWindows
        || JSON.stringify(draftDockFavorites) !== JSON.stringify(preferences.dockFavorites || [])
        || draftAtlasPreviews !== preferences.atlasPreviews
        || draftListeningRoom !== preferences.listeningRoom
        || draftVisualizer !== preferences.visualizerEnabled
        || draftAudioAnalysis !== preferences.audioAnalysisEnabled
        || draftColorResponse !== preferences.colorResponseEnabled
        || draftVisualizerStyle !== preferences.visualizerStyle
        || draftOsdEnabled !== preferences.osdEnabled
        || draftClipboardHistory !== preferences.clipboardHistoryEnabled
        || draftCaptureOcr !== preferences.captureOcrEnabled
        || draftLockOnIdle !== preferences.lockOnIdleEnabled
        || draftIdleLockSeconds !== preferences.idleLockSeconds
        || draftScreenOffOnIdle !== preferences.screenOffOnIdleEnabled
        || draftScreenOffSeconds !== preferences.screenOffSeconds
        || draftLockBeforeSuspend !== preferences.lockBeforeSuspendEnabled
        || draftApplicationTheme !== preferences.applicationTheme

    Component.onCompleted: { resetDraft(); page = shell.studioPage }
    onPageChanged: if (shell && shell.studioPage !== page) shell.studioPage = page
    Connections {
        target: shell
        function onStudioPageChanged() {
            if (!studio.dirty) studio.page = shell.studioPage
        }
    }
    Keys.onEscapePressed: function(event) { cancelDraft(); event.accepted = true }

    Rectangle {
        anchors.fill: parent
        // Preferences can be opened above private application content. Keep
        // the staging plane opaque, as INDEX, MIX and Atlas already are.
        color: theme.plum
        MouseArea { anchors.fill: parent; onClicked: studio.cancelDraft() }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(960, parent.width - 72)
        height: Math.min(740, parent.height - 96)
        color: theme.panel
        border.color: theme.line
        border.width: 1
        radius: 0

        MouseArea { anchors.fill: parent; onClicked: mouse.accepted = true }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            spacing: 18

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "STUDIO"
                    color: theme.paper
                    font.family: "Noto Sans"
                    font.pixelSize: 24
                    font.bold: true
                    Layout.fillWidth: true
                }
                Text {
                    text: dirty ? "UNAPPLIED CHANGES" : "PERSONAL FIELD"
                    color: dirty ? theme.accent : theme.muted
                    font.family: "Noto Sans"
                    font.pixelSize: 11
                }
                Button {
                    text: "ESC"
                    onClicked: studio.cancelDraft()
                    background: Rectangle { color: "transparent" }
                    contentItem: Text { text: parent.text; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 24

                ColumnLayout {
                    Layout.preferredWidth: 168
                    Layout.minimumWidth: 168
                    Layout.maximumWidth: 168
                    Layout.fillHeight: true
                    spacing: 6

                    Text { text: "PERSONALIZATION"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10; Layout.bottomMargin: 8 }
                    Ui.AHButton {
                        theme: studio.theme
                        text: "01  APPEARANCE"
                        onClicked: studio.page = 0
                        tone: studio.page === 0 ? "selected" : "quiet"
                        Layout.fillWidth: true
                    }
                    Ui.AHButton {
                        theme: studio.theme
                        text: "02  ATMOSPHERE"
                        onClicked: studio.page = 1
                        tone: studio.page === 1 ? "selected" : "quiet"
                        Layout.fillWidth: true
                    }
                    Ui.AHButton {
                        theme: studio.theme
                        text: "03  DESK"
                        onClicked: studio.page = 2
                        tone: studio.page === 2 ? "selected" : "quiet"
                        Layout.fillWidth: true
                    }
                    Ui.AHButton {
                        theme: studio.theme
                        text: "04  PROFILES"
                        onClicked: studio.page = 3
                        tone: studio.page === 3 ? "selected" : "quiet"
                        Layout.fillWidth: true
                    }
                    Item { Layout.fillHeight: true }
                    Text { text: "Changes stay local until\nyou choose APPLY."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; lineHeight: 1.2; Layout.fillWidth: true }
                }

                Rectangle { Layout.fillHeight: true; width: 1; color: theme.line }

                Loader {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    sourceComponent: studio.page === 0 ? appearancePage
                                   : studio.page === 1 ? atmospherePage
                                   : studio.page === 2 ? deskPage : profilePage
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text { text: preferences.status; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideRight }
                Button {
                    text: "RESET"
                    onClicked: studio.resetDraft()
                    enabled: studio.dirty
                    background: Rectangle { color: "transparent"; border.color: parent.enabled ? theme.line : "transparent"; border.width: 1; radius: 4 }
                    contentItem: Text { text: parent.text; color: parent.enabled ? theme.muted : theme.line; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                }
                Button {
                    text: "CANCEL"
                    onClicked: studio.cancelDraft()
                    background: Rectangle { color: "transparent"; border.color: theme.line; border.width: 1; radius: 4 }
                    contentItem: Text { text: parent.text; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                }
                Button {
                    text: "APPLY"
                    onClicked: studio.applyDraft()
                    enabled: studio.dirty && !preferences.saving
                    background: Rectangle { color: parent.enabled ? theme.accent : theme.line; radius: 4 }
                    contentItem: Text { text: parent.text; color: theme.inkDeep; font.family: "Noto Sans"; font.pixelSize: 11; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                }
            }
        }
    }

    Component {
        id: sectionTitle
        Text {
            required property string heading
            required property string description
            text: heading
            color: theme.paper
            font.family: "Noto Sans"
            font.pixelSize: 21
            font.bold: true
        }
    }

    Component {
        id: appearancePage
        Flickable {
            id: appearanceFlick
            clip: true
            contentWidth: width
            contentHeight: appearanceColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: appearanceColumn
                width: appearanceFlick.width
                spacing: 18
                Text { text: "Appearance"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 21; font.bold: true }
                Text { text: "Tune the material and pace of the field without changing its structure."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }

                Text { text: "APPLICATION FIELD"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                Text { text: "Set the dark preference only for applications launched inside Hyprland. GNOME, KDE, global GSettings and Qt platform themes remain untouched."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Ui.AHSegmented {
                    theme: studio.theme
                    values: ["DARK", "SYSTEM"]
                    current: studio.draftApplicationTheme === "system" ? "SYSTEM" : "DARK"
                    onCurrentChanged: studio.draftApplicationTheme = current === "SYSTEM" ? "system" : "dark"
                    Layout.fillWidth: true
                }

                Text { text: "PALETTE"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Button { text: "AFTER HOURS"; checkable: true; checked: studio.draftPalette === "after-hours"; onClicked: studio.draftPalette = "after-hours"; Layout.fillWidth: true; background: Rectangle { color: parent.checked ? theme.panelRaised : "transparent"; border.color: parent.checked ? theme.accent : theme.line; border.width: 1; radius: 4 }
                        contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                    Button { text: "PAPER NIGHT"; checkable: true; checked: studio.draftPalette === "paper-night"; onClicked: studio.draftPalette = "paper-night"; Layout.fillWidth: true; background: Rectangle { color: parent.checked ? theme.panelRaised : "transparent"; border.color: parent.checked ? theme.accent : theme.line; border.width: 1; radius: 4 }
                        contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                }

                Text { text: "ACCENT"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: ["coral", "rose", "gold", "violet"]
                        delegate: Button {
                            required property string modelData
                            text: modelData.toUpperCase()
                            checkable: true
                            checked: studio.draftAccent === modelData
                            onClicked: studio.draftAccent = modelData
                            Layout.fillWidth: true
                            background: Rectangle { color: modelData === "coral" ? theme.coral : modelData === "rose" ? theme.rose : modelData === "gold" ? theme.gold : theme.violet; opacity: parent.checked ? 1 : 0.55; radius: 4; border.color: parent.checked ? theme.paper : "transparent"; border.width: 2 }
                            contentItem: Text { text: parent.text; color: modelData === "gold" ? theme.inkDeep : theme.paper; font.family: "Noto Sans"; font.pixelSize: 10; font.bold: parent.checked; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Surface opacity"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 13; Layout.fillWidth: true }
                    Text { text: Math.round(studio.draftSurfaceOpacity * 100) + "%"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 12 }
                }
                Slider { from: 0.72; to: 0.98; value: studio.draftSurfaceOpacity; Layout.fillWidth: true; onMoved: studio.draftSurfaceOpacity = value }

                Text { text: "DENSITY"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{ id: "compact", label: "COMPACT" }, { id: "balanced", label: "BALANCED" }, { id: "open", label: "OPEN" }]
                        delegate: Button {
                            required property var modelData
                            text: modelData.label
                            checkable: true
                            checked: studio.draftDensity === modelData.id
                            onClicked: studio.chooseDensity(modelData.id)
                            Layout.fillWidth: true
                            background: Rectangle { color: parent.checked ? theme.panelRaised : "transparent"; border.color: parent.checked ? theme.accent : theme.line; border.width: 1; radius: 4 }
                            contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                        }
                    }
                }

                CheckBox { text: "Use motion for meaningful state changes"; checked: studio.draftMotion; onToggled: studio.draftMotion = checked; contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 13; leftPadding: 30; verticalAlignment: Text.AlignVCenter } }
                CheckBox { text: "Reduced motion"; checked: studio.draftReducedMotion; onToggled: studio.draftReducedMotion = checked; contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 13; leftPadding: 30; verticalAlignment: Text.AlignVCenter } }
                Text { text: "Animation scale"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
                Slider { from: 0.5; to: 1.5; value: studio.draftMotionScale; enabled: studio.draftMotion && !studio.draftReducedMotion; Layout.fillWidth: true; onMoved: studio.draftMotionScale = value }

            }
        }
    }

    Component {
        id: atmospherePage
        Flickable {
            id: atmosphereFlick
            clip: true
            contentWidth: width
            contentHeight: atmosphereColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: atmosphereColumn
                width: atmosphereFlick.width
                spacing: 16
                Text { text: "Atmosphere"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 21; font.bold: true }
                Text { text: "Choose a complementary pair. Local images stay on this machine and are excluded from portable profiles."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Repeater {
                        model: ["pigment-room", "nocturne-field", "nocturne-litho"]
                        delegate: Button {
                            required property string modelData
                            text: modelData.replace("-", " ").toUpperCase()
                            checkable: true
                            checked: studio.draftBackgroundSet === modelData
                            onClicked: studio.draftBackgroundSet = modelData
                            Layout.fillWidth: true
                            background: Rectangle { color: parent.checked ? theme.panelRaised : "transparent"; border.color: parent.checked ? theme.accent : theme.line; border.width: 1; radius: 4 }
                            contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14
                    Text { text: "MATERIAL STUDY"; color: theme.accent; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                    Text { text: studio.atmosphereNote(); color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 12; Layout.fillWidth: true; elide: Text.ElideRight }
                    Row {
                        spacing: 4
                        Repeater {
                            model: studio.atmosphereSwatches()
                            delegate: Rectangle { required property string modelData; width: 18; height: 10; color: modelData; border.color: theme.line; border.width: 1 }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 130
                    spacing: 10
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; color: theme.darkPlum; border.color: theme.line; border.width: 1; radius: 2; clip: true
                        Image { id: leftPreview; anchors.fill: parent; source: studio.draftSource("left"); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { anchors.left: parent.left; anchors.bottom: parent.bottom; width: parent.width; height: 24; color: theme.inkDeep; opacity: 0.78 }
                        Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: "A / PRIMARY FIELD"; color: theme.paper; font.family: "Noto Sans Mono"; font.pixelSize: 9 }
                        Text { anchors.centerIn: parent; visible: leftPreview.status !== Image.Ready; text: "LEFT"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; color: theme.darkPlum; border.color: theme.line; border.width: 1; radius: 2; clip: true
                        Image { id: rightPreview; anchors.fill: parent; source: studio.draftSource("right"); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { anchors.left: parent.left; anchors.bottom: parent.bottom; width: parent.width; height: 24; color: theme.inkDeep; opacity: 0.78 }
                        Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: "B / COUNTER FIELD"; color: theme.paper; font.family: "Noto Sans Mono"; font.pixelSize: 9 }
                        Text { anchors.centerIn: parent; visible: rightPreview.status !== Image.Ready; text: "RIGHT"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11 }
                    }
                }
                Text { text: "LOCAL IMAGE OVERRIDES"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Button { text: "CHOOSE LEFT"; onClicked: leftDialog.open(); Layout.fillWidth: true; background: Rectangle { color: "transparent"; border.color: theme.line; border.width: 1; radius: 4 }
                        contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                    Button { text: "CHOOSE RIGHT"; onClicked: rightDialog.open(); Layout.fillWidth: true; background: Rectangle { color: "transparent"; border.color: theme.line; border.width: 1; radius: 4 }
                        contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                }
                Text { text: "A local override is used only when CUSTOM is selected. Apply restarts the existing wallpaper helper; it does not change monitor geometry."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Button { text: "USE LOCAL OVERRIDES"; enabled: studio.draftBackgroundLeft.length > 0 || studio.draftBackgroundRight.length > 0; onClicked: studio.draftBackgroundSet = "custom"; background: Rectangle { color: parent.enabled ? theme.panelRaised : "transparent"; border.color: parent.enabled ? theme.accent : theme.line; border.width: 1; radius: 4 }
                    contentItem: Text { text: parent.text; color: parent.enabled ? theme.paper : theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
            }
        }
    }

    Component {
        id: deskPage
        Flickable {
            id: deskFlick
            clip: true
            contentWidth: width
            contentHeight: deskColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: deskColumn
                width: deskFlick.width
                spacing: 18
                Text { text: "Desk"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 21; font.bold: true }
                Text { text: "Keep the instrument line quiet when it is not helping you work."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Text { text: "BAR POSITION"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Button { text: "TOP"; checkable: true; checked: studio.draftBarPosition === "top"; onClicked: studio.draftBarPosition = "top"; Layout.fillWidth: true; background: Rectangle { color: parent.checked ? theme.panelRaised : "transparent"; border.color: parent.checked ? theme.accent : theme.line; border.width: 1; radius: 4 }
                        contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                    Button { text: "BOTTOM"; checkable: true; checked: studio.draftBarPosition === "bottom"; onClicked: studio.draftBarPosition = "bottom"; Layout.fillWidth: true; background: Rectangle { color: parent.checked ? theme.panelRaised : "transparent"; border.color: parent.checked ? theme.accent : theme.line; border.width: 1; radius: 4 }
                        contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "LIVING CANVAS"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Use the spatial field on empty workspaces"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftCanvasEnabled; onToggled: studio.draftCanvasEnabled = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftCanvasEnabled && studio.draftContextualDesk
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Composition"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true }
                    Ui.AHSegmented {
                        theme: studio.theme
                        values: ["orbit", "editorial"]
                        current: studio.draftCanvasLayout
                        onCurrentChanged: if (current !== studio.draftCanvasLayout) studio.draftCanvasLayout = current
                        Layout.preferredWidth: 250
                    }
                }
                Text { text: "Orbit places real favorite applications around the workspace mark. Editorial gives the clock and application index a quieter reading order. Both launch real desktop entries; neither adds a resident service."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Text { text: "VISIBLE COMPONENTS"; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 10 }
                CheckBox { text: "Workspaces"; checked: studio.draftShowWorkspaces; onToggled: studio.draftShowWorkspaces = checked; contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 13; leftPadding: 30; verticalAlignment: Text.AlignVCenter } }
                CheckBox { text: "Media context"; checked: studio.draftShowMedia; onToggled: studio.draftShowMedia = checked; contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 13; leftPadding: 30; verticalAlignment: Text.AlignVCenter } }
                CheckBox { text: "Clock and date"; checked: studio.draftShowClock; onToggled: studio.draftShowClock = checked; contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 13; leftPadding: 30; verticalAlignment: Text.AlignVCenter } }
                CheckBox { text: "Network state"; checked: studio.draftShowNetwork; onToggled: studio.draftShowNetwork = checked; contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 13; leftPadding: 30; verticalAlignment: Text.AlignVCenter } }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "LIVING DESK"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Show an ambient field on empty workspaces"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftContextualDesk; onToggled: studio.draftContextualDesk = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftContextualDesk
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Include real MPRIS context when available"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftContextualMedia; onToggled: studio.draftContextualMedia = checked }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "APPLICATION FIELD"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                Text { text: "A persistent per-monitor shelf gives the desktop a visible starting point and makes open windows returnable without learning Hyprland first."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Show the application shelf"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftDockEnabled; onToggled: studio.draftDockEnabled = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftDockEnabled
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Show open windows beside favorites"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftDockShowOpenWindows; onToggled: studio.draftDockShowOpenWindows = checked }
                }
                Text { text: "DOCK BEHAVIOUR"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                Ui.AHSegmented {
                    theme: studio.theme
                    enabled: studio.draftDockEnabled
                    opacity: enabled ? 1 : 0.45
                    values: ["persistent", "floating", "auto-hide", "smart"]
                    current: studio.draftDockMode
                    onCurrentChanged: if (current !== studio.draftDockMode) studio.draftDockMode = current
                    Layout.fillWidth: true
                }
                Text {
                    text: studio.draftDockMode === "persistent"
                        ? "Reserves only the shelf's measured height; windows never sit behind it."
                        : studio.draftDockMode === "floating"
                        ? "Floats above the lower edge without changing the tiled layout."
                        : studio.draftDockMode === "auto-hide"
                        ? "Hides while a workspace is occupied and reveals from the lower edge."
                        : "Remains for an empty or single-window workspace; hides for denser work."
                    color: theme.muted
                    font.family: theme.bodyFont
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Text { text: "FAVORITES / UP TO 8"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                ListView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 128
                    clip: true
                    spacing: 2
                    model: studio.dockCandidates
                    delegate: CheckBox {
                        required property var modelData
                        width: ListView.view.width
                        height: 28
                        enabled: studio.draftDockEnabled
                        checked: studio.draftDockFavorites.indexOf(modelData.id) >= 0
                        text: modelData.name || modelData.id
                        onToggled: studio.toggleFavorite(modelData.id, checked)
                        contentItem: Text { text: parent.text; color: parent.enabled ? theme.paper : theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; leftPadding: 28; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
                    }
                }
                Text { text: "Favorites are portable desktop-entry identifiers. You can also pin, unpin and move them directly from the application shelf; no arbitrary commands are accepted."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "ATLAS"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Allow one in-memory window preview per visible card"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftAtlasPreviews; onToggled: studio.draftAtlasPreviews = checked }
                }
                Text { text: "Previews use the compositor capture protocol only while Atlas is open; frames are not written to disk. Geometry-only mode remains the default and is the safer portable fallback."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Text { text: "Display geometry, refresh rate and VRR stay outside Studio. They require a separate confirmed recovery path."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "SOUND FIELD"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Enable Listening Room controls"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftListeningRoom; onToggled: studio.draftListeningRoom = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftListeningRoom
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Show the audio response when a surface is open"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftVisualizer; onToggled: studio.draftVisualizer = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftVisualizer && studio.draftListeningRoom
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Allow real PipeWire peak analysis"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftAudioAnalysis; onToggled: studio.draftAudioAnalysis = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftVisualizer && studio.draftListeningRoom
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Let the palette respond to peaks"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftColorResponse; onToggled: studio.draftColorResponse = checked }
                }
                Text { text: "VISUAL LANGUAGE"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                Ui.AHSegmented {
                    theme: studio.theme
                    values: ["ribbons", "orbit", "quiet"]
                    current: studio.draftVisualizerStyle
                    onCurrentChanged: if (current !== studio.draftVisualizerStyle) studio.draftVisualizerStyle = current
                    Layout.fillWidth: true
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "EVERYDAY INSTRUMENTS"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Show the contextual volume and attention response"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftOsdEnabled; onToggled: studio.draftOsdEnabled = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Enable screenshot-to-text actions"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftCaptureOcr; onToggled: studio.draftCaptureOcr = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Keep an optional local clipboard history"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftClipboardHistory; onToggled: studio.draftClipboardHistory = checked }
                }
                Text { text: "Clipboard history is off by default. When enabled it uses cliphist locally, never a network service; install the optional backend before turning it on."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
                Text { text: "SESSION RHYTHM"; color: theme.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Lock after inactivity"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftLockOnIdle; onToggled: studio.draftLockOnIdle = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftLockOnIdle
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Lock delay"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true }
                    Ui.AHSegmented { theme: studio.theme; values: ["10 MIN", "15 MIN", "30 MIN"]; current: studio.draftIdleLockSeconds === 600 ? "10 MIN" : studio.draftIdleLockSeconds === 1800 ? "30 MIN" : "15 MIN"; onCurrentChanged: if (current === "10 MIN") studio.draftIdleLockSeconds = 600; else if (current === "30 MIN") studio.draftIdleLockSeconds = 1800; else studio.draftIdleLockSeconds = 900; Layout.preferredWidth: 250 }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Turn displays off after the lock"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftScreenOffOnIdle; onToggled: studio.draftScreenOffOnIdle = checked }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: studio.draftScreenOffOnIdle
                    opacity: enabled ? 1 : 0.45
                    Text { text: "Display-off delay"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true }
                    Ui.AHSegmented { theme: studio.theme; values: ["20 MIN", "30 MIN", "60 MIN"]; current: studio.draftScreenOffSeconds === 1200 ? "20 MIN" : studio.draftScreenOffSeconds === 3600 ? "60 MIN" : "30 MIN"; onCurrentChanged: if (current === "20 MIN") studio.draftScreenOffSeconds = 1200; else if (current === "60 MIN") studio.draftScreenOffSeconds = 3600; else studio.draftScreenOffSeconds = 1800; Layout.preferredWidth: 250 }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Lock before suspend"; color: theme.paper; font.family: theme.bodyFont; font.pixelSize: 13; Layout.fillWidth: true }
                    Ui.AHSwitch { theme: studio.theme; checked: studio.draftLockBeforeSuspend; onToggled: studio.draftLockBeforeSuspend = checked }
                }
                Text { text: "These values are rendered into hypridle's user configuration. Existing applications may inhibit idle through D-Bus, systemd or Wayland; After Hours does not override those requests."; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            }
        }
    }

    Component {
        id: profilePage
        ColumnLayout {
            spacing: 18
            Text { text: "Profiles"; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 21; font.bold: true }
            Text { text: "Portable profiles contain validated universal choices. Local image paths remain on this machine."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            Button { text: "EXPORT PORTABLE PROFILE"; onClicked: exportDialog.open(); Layout.fillWidth: true; background: Rectangle { color: theme.panelRaised; border.color: theme.line; border.width: 1; radius: 4 }
                contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
            Button { text: "IMPORT VALIDATED PROFILE"; onClicked: importDialog.open(); Layout.fillWidth: true; background: Rectangle { color: "transparent"; border.color: theme.line; border.width: 1; radius: 4 }
                contentItem: Text { text: parent.text; color: theme.paper; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
            Rectangle { Layout.fillWidth: true; height: 1; color: theme.line }
            Text { text: "Restore the versioned defaults. This is reversible only through a profile export or the backup created before installation."; color: theme.muted; font.family: "Noto Sans"; font.pixelSize: 12; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Button { text: "RESTORE DEFAULTS"; onClicked: { preferences.resetDefaults(); studio.resetDraft() } Layout.fillWidth: true; background: Rectangle { color: "transparent"; border.color: theme.accent; border.width: 1; radius: 4 }
                contentItem: Text { text: parent.text; color: theme.accent; font.family: "Noto Sans"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
            Item { Layout.fillHeight: true }
        }
    }

    FileDialog {
        id: leftDialog
        title: "Choose a left monitor image"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.svg)"]
        onAccepted: { studio.draftBackgroundLeft = preferences.pathFromUrl(selectedFile); studio.draftBackgroundSet = "custom" }
    }

    FileDialog {
        id: rightDialog
        title: "Choose a right monitor image"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.svg)"]
        onAccepted: { studio.draftBackgroundRight = preferences.pathFromUrl(selectedFile); studio.draftBackgroundSet = "custom" }
    }

    FileDialog {
        id: exportDialog
        title: "Export After Hours profile"
        fileMode: FileDialog.SaveFile
        nameFilters: ["After Hours profile (*.json)"]
        onAccepted: preferences.exportProfile(preferences.pathFromUrl(selectedFile))
    }

    FileDialog {
        id: importDialog
        title: "Import After Hours profile"
        fileMode: FileDialog.OpenFile
        nameFilters: ["After Hours profile (*.json)"]
        onAccepted: preferences.importProfile(preferences.pathFromUrl(selectedFile))
    }
}
