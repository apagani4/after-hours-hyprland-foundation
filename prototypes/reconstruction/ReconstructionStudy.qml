import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "./" as Local

// High-fidelity visual study, not a production shell component. The three
// modes deliberately change the spatial grammar of the whole desktop rather
// than recolouring the same bar and dock.
Item {
    id: study

    required property string mode
    required property string scenario
    required property var screen
    required property string assetRoot

    property bool secondary: screen && Number(screen.x) > 0
    property bool launcherOpen: scenario === "launcher"
    property bool controlsOpen: scenario === "controls"
    property bool appsOpen: scenario === "apps" || launcherOpen || controlsOpen
    property string hovered: ""

    property color ink: mode === "margin" ? "#201923" : "#F8F1EB"
    property color inkSoft: mode === "margin" ? "#5A4C55" : "#C9BBC5"
    property color paper: mode === "margin" ? "#F7EFE6" : "#15101B"
    property color paperRaised: mode === "margin" ? "#FFF9F2" : "#211827"
    property color line: mode === "margin" ? "#201923" : "#F8F1EB"
    property color accent: mode === "lumen" ? "#F4B37A" : mode === "orrery" ? "#9DD8D0" : "#C85D59"
    property color accentTwo: mode === "lumen" ? "#D97C89" : mode === "orrery" ? "#D7A5E6" : "#3C6B75"
    property color shadow: "#07060B"
    property string displayFace: mode === "margin" ? "Noto Serif Display" : "Noto Sans"
    property string bodyFace: "Noto Sans"
    property string monoFace: "Noto Sans Mono"

    property var apps: [
        { name: "Kitty", icon: "kitty", desktopId: "kitty", glyph: "⌁", detail: "Terminal" },
        { name: "Dolphin", icon: "org.kde.dolphin", desktopId: "org.kde.dolphin", glyph: "◇", detail: "Files" },
        { name: "Firefox", icon: "firefox", desktopId: "firefox", glyph: "◉", detail: "Browser" },
        { name: "Studio", icon: "applications-graphics", desktopId: "org.gnome.Nautilus", glyph: "✦", detail: "Project" }
    ]

    function imageSource(name) {
        if (Quickshell.hasThemeIcon(name)) return Quickshell.iconPath(name, true)
        return ""
    }

    function bgName() {
        if (mode === "lumen") return secondary ? "nocturne-litho-right.png" : "nocturne-litho-left.png"
        if (mode === "orrery") return secondary ? "pigment-room-right.png" : "pigment-room-left.png"
        return secondary ? "nocturne-right.png" : "nocturne-left.png"
    }

    function bgSource() {
        return assetRoot.length > 0 ? "file://" + assetRoot + "/backgrounds/" + bgName() : ""
    }

    function surfaceTitle() {
        if (mode === "lumen") return "LUMEN / NIGHT STUDY"
        if (mode === "orrery") return "ORRERY / A DESK IN MOTION"
        return "MARGIN / WORKING EDITION"
    }

    function clickHint() {
        if (launcherOpen) return "SEARCH / APPLICATIONS / ACTIONS"
        if (controlsOpen) return "SOUND / ATTENTION / SESSION"
        return mode === "lumen" ? "THE DESK IS A ROOM, NOT A DASHBOARD"
            : mode === "orrery" ? "THE SURFACES FOLLOW THE WORK"
            : "A QUIET EDGE FOR ORDINARY WORK"
    }

    function openScenario(next) {
        // The study can be driven by a pointer without touching compositor
        // state. This is intentionally a visual decision tool.
        study.scenario = next
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
            if (study.launcherOpen || study.controlsOpen) {
                study.openScenario("apps")
                event.accepted = true
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: mode === "margin" ? "#EADFD3" : "#100C17"
    }

    Image {
        anchors.fill: parent
        source: study.bgSource()
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: mode === "margin" ? 0.30 : mode === "orrery" ? 0.62 : 0.46
    }

    Rectangle {
        anchors.fill: parent
        color: mode === "margin" ? Qt.rgba(0.94, 0.88, 0.82, 0.66)
                                   : Qt.rgba(0.05, 0.035, 0.08, mode === "orrery" ? 0.28 : 0.46)
    }

    // A restrained grain-like field made from repeated hairlines. It is
    // static and cheap; the proposal does not need a permanent renderer.
    Repeater {
        model: mode === "margin" ? 34 : 42
        delegate: Rectangle {
            required property int index
            x: index * 64 - 120
            y: 0
            width: 1
            height: parent.height
            rotation: mode === "margin" ? 12 : -16
            color: mode === "margin" ? Qt.rgba(0.12, 0.08, 0.08, 0.035)
                                     : Qt.rgba(1, 1, 1, 0.035)
        }
    }

    // ──────────────────────────────────────────────────────────── LUMEN
    Item {
        id: lumen
        anchors.fill: parent
        visible: mode === "lumen"

        Rectangle {
            x: 28; y: 22; width: parent.width - 56; height: 42
            color: Qt.rgba(0.07, 0.045, 0.10, 0.88)
            border.color: Qt.rgba(0.98, 0.88, 0.80, 0.28)
            border.width: 1
        }
        Rectangle { x: 28; y: 22; width: 112; height: 3; color: study.accent }
        Text {
            x: 52; y: 34; text: "AFTER HOURS"
            color: study.ink; font.family: study.monoFace; font.pixelSize: 10
            font.letterSpacing: 2.2
        }
        Row {
            x: 210; y: 32; spacing: 26
            Repeater {
                model: ["01", "02", "03", "04", "05", "06"]
                delegate: Item {
                    required property string modelData
                    width: 26; height: 22
                    Text {
                        anchors.centerIn: parent; text: modelData
                        color: modelData === "03" ? study.accent : study.inkSoft
                        font.family: study.monoFace; font.pixelSize: 12
                        font.bold: modelData === "03"
                    }
                    Rectangle {
                        visible: modelData === "03"
                        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                        width: 22; height: 2; color: study.accent
                    }
                    MouseArea { anchors.fill: parent; onClicked: study.hovered = "workspace " + modelData }
                }
            }
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 54; y: 31
            text: "WED 09 DEC  /  20:01"
            color: study.ink; font.family: study.monoFace; font.pixelSize: 11
        }

        Text {
            x: 74; y: 180; text: secondary ? "SECOND ROOM" : "LATE WORK"
            color: study.accent; font.family: study.monoFace; font.pixelSize: 11
            font.letterSpacing: 2.5
        }
        Text {
            x: 68; y: 208; text: secondary ? "A quieter edge" : "Make space for the work"
            color: study.ink; font.family: study.displayFace; font.pixelSize: 52
            font.bold: true
        }
        Text {
            x: 74; y: 282; text: secondary ? "music / light / distance" : "A desk that changes scale when attention changes."
            color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 16
        }
        Rectangle { x: 74; y: 326; width: 154; height: 2; color: study.accent }
        Text {
            x: 74; y: 350; text: study.clickHint()
            color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10
            font.letterSpacing: 1.15
        }

        // Lumen's dock is a small working shelf, not a full-width tray.
        Rectangle {
            id: lumenDockShadow
            x: secondary ? parent.width - 422 : 70; y: parent.height - 132
            width: 352; height: 76; color: study.shadow; opacity: 0.45
        }
        Rectangle {
            id: lumenDock
            x: secondary ? parent.width - 430 : 62; y: parent.height - 140
            width: 352; height: 76
            color: Qt.rgba(0.08, 0.052, 0.11, 0.96)
            border.color: Qt.rgba(0.98, 0.88, 0.80, 0.36); border.width: 1
        }
        Rectangle { x: lumenDock.x; y: lumenDock.y; width: 68; height: 3; color: study.accentTwo }
        Row {
            x: lumenDock.x + 16; y: lumenDock.y + 13; spacing: 10
            Repeater {
                model: study.apps
                delegate: Item {
                    required property var modelData
                    width: 68; height: 52
                    Rectangle {
                        anchors.fill: parent; anchors.margins: -4
                        color: mouse.containsMouse ? Qt.rgba(1,1,1,0.10) : "transparent"
                        border.color: mouse.containsMouse ? study.accent : "transparent"; border.width: 1
                    }
                    Local.AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 0; size: 31; iconName: modelData.icon; desktopId: modelData.desktopId; fallback: modelData.glyph }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; text: modelData.name; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 10 }
                    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: study.hovered = modelData.name }
                }
            }
        }
        Text { x: parent.width - 72; y: parent.height - 110; text: "⌘  SPACE"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10 }

        // A real-looking application field so the apps study reads as a
        // desktop, not as a collection of floating cards.
        Item {
            visible: study.appsOpen
            anchors.fill: parent
            Rectangle { x: 56; y: 410; width: parent.width * 0.55; height: 330; color: Qt.rgba(0.04,0.03,0.06,0.94); border.color: study.accent; border.width: 1 }
            Text { x: 82; y: 438; text: "KITTY  /  terminal"; color: study.ink; font.family: study.monoFace; font.pixelSize: 12 }
            Text { x: 82; y: 478; text: "after-hours  ~  a field for real work"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 15 }
            Text { x: 82; y: 512; text: "$ open the next thing\n$ keep the useful parts\n$ leave room for the rest"; color: study.accent; font.family: study.monoFace; font.pixelSize: 14; lineHeight: 1.55 }
            Rectangle { x: parent.width * 0.55 + 82; y: 410; width: parent.width * 0.35; height: 330; color: Qt.rgba(0.96,0.91,0.86,0.90); border.color: study.accentTwo; border.width: 1 }
            Text { x: parent.width * 0.55 + 108; y: 438; text: "DOLPHIN  /  files"; color: "#241B25"; font.family: study.monoFace; font.pixelSize: 12 }
            Text { x: parent.width * 0.55 + 108; y: 486; text: "PROJECTS\n  after-hours\n  references\n  exports"; color: "#5D4C58"; font.family: study.bodyFace; font.pixelSize: 16; lineHeight: 1.45 }
        }

        // Lumen launcher: an index sheet that grows from the shelf.
        Rectangle {
            visible: study.launcherOpen
            x: 220; y: 150; width: 650; height: 560
            color: Qt.rgba(0.97,0.93,0.89,0.98); border.color: study.accentTwo; border.width: 1
        }
        Text { visible: study.launcherOpen; x: 252; y: 186; text: "OPEN"; color: "#2A1D29"; font.family: study.displayFace; font.pixelSize: 36; font.bold: true }
        Text { visible: study.launcherOpen; x: 256; y: 235; text: "Search applications, windows and actions"; color: "#725E6B"; font.family: study.bodyFace; font.pixelSize: 14 }
        Rectangle { visible: study.launcherOpen; x: 252; y: 276; width: 570; height: 56; color: "#E8DAD2"; border.color: study.accent; border.width: 1 }
        Text { visible: study.launcherOpen; x: 276; y: 294; text: "⌕   Type to find something"; color: "#7C6772"; font.family: study.bodyFace; font.pixelSize: 16 }
        Column { visible: study.launcherOpen; x: 252; y: 366; spacing: 10; Repeater { model: study.apps; delegate: Row { required property var modelData; spacing: 16; Local.AppIcon { size: 30; iconName: modelData.icon; desktopId: modelData.desktopId; fallback: modelData.glyph } Column { Text { text: modelData.name; color: "#2A1D29"; font.family: study.bodyFace; font.pixelSize: 15; font.bold: true } Text { text: modelData.detail + "  ·  open"; color: "#806B75"; font.family: study.monoFace; font.pixelSize: 10 } } } } }

        // Lumen control sheet uses a warm material and direct controls.
        Rectangle { visible: study.controlsOpen; x: parent.width - 470; y: 108; width: 390; height: 540; color: Qt.rgba(0.96,0.91,0.86,0.98); border.color: study.accentTwo; border.width: 1 }
        Text { visible: study.controlsOpen; x: parent.width - 438; y: 142; text: "ROOM CONTROLS"; color: "#2A1D29"; font.family: study.displayFace; font.pixelSize: 26; font.bold: true }
        Text { visible: study.controlsOpen; x: parent.width - 438; y: 182; text: "sound / attention / session"; color: "#806B75"; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.0 }
        Column { visible: study.controlsOpen; x: parent.width - 438; y: 240; spacing: 22; Repeater { model: [{n:"Output",v:"68%"},{n:"Microphone",v:"Ready"},{n:"Attention",v:"Quiet"},{n:"Session",v:"Unlocked"}]; delegate: Item { required property var modelData; width: 320; height: 58; Text { text: modelData.n; color: "#4E3D49"; font.family: study.bodyFace; font.pixelSize: 14 } Text { anchors.right: parent.right; text: modelData.v; color: study.accentTwo; font.family: study.monoFace; font.pixelSize: 13; font.bold: true } Rectangle { y: 31; width: parent.width; height: 2; color: "#D7C5BC" } Rectangle { y: 31; width: parent.width * 0.68; height: 2; color: study.accent } } } }
    }

    // ──────────────────────────────────────────────────────────── ORRERY
    Item {
        id: orrery
        anchors.fill: parent
        visible: mode === "orrery"

        // The top edge is a continuous piece of material; controls are cut
        // into it instead of being repeated cards.
        Rectangle { x: 34; y: 24; width: parent.width - 68; height: 48; color: Qt.rgba(0.04,0.07,0.09,0.88); border.color: Qt.rgba(0.62,0.85,0.82,0.45); border.width: 1 }
        Rectangle { x: 34; y: 24; width: parent.width * 0.22; height: 3; color: study.accent }
        Text { x: 64; y: 39; text: "01  02  03  04  05"; color: study.ink; font.family: study.monoFace; font.pixelSize: 13; font.bold: true }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 40; text: "ORRERY  /  THE DESK IN MOTION"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.4 }
        Text { anchors.right: parent.right; anchors.rightMargin: 62; y: 39; text: "20:01  ·  WED 09"; color: study.ink; font.family: study.monoFace; font.pixelSize: 12 }

        Text { x: 74; y: 178; text: secondary ? "SECOND MONITOR" : "CURRENTLY"; color: study.accent; font.family: study.monoFace; font.pixelSize: 11; font.letterSpacing: 1.8 }
        Text { x: 70; y: 207; text: secondary ? "LISTENING" : "IN THE ROOM"; color: study.ink; font.family: study.displayFace; font.pixelSize: 55; font.bold: true }
        Text { x: 76; y: 282; text: secondary ? "soft light / open space" : "three things are open, and none of them need a panel"; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 15 }

        // Side instrument: workspaces and the live application field share an
        // axis. This is deliberately neither a conventional bottom dock nor
        // an orbital widget layout.
        Rectangle { x: 72; y: 360; width: 260; height: 410; color: Qt.rgba(0.04,0.07,0.09,0.90); border.color: Qt.rgba(0.62,0.85,0.82,0.38); border.width: 1 }
        Text { x: 100; y: 390; text: "SPACES"; color: study.accent; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.8 }
        Column { x: 100; y: 430; spacing: 14; Repeater { model: ["01  open field", "02  terminal", "03  browser", "04  notes", "05  play"]; delegate: Item { required property string modelData; width: 192; height: 34; Text { text: modelData; color: modelData.indexOf("02") >= 0 ? study.ink : study.inkSoft; font.family: study.bodyFace; font.pixelSize: 14; font.bold: modelData.indexOf("02") >= 0 } Rectangle { visible: modelData.indexOf("02") >= 0; anchors.right: parent.right; y: 5; width: 8; height: 8; radius: 4; color: study.accent } } } }
        Text { x: 100; y: 718; text: "⌘  R  /  OVERVIEW"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10 }

        Item {
            visible: study.appsOpen
            x: 386; y: 360; width: parent.width - 470; height: 410
            Rectangle { anchors.fill: parent; color: Qt.rgba(0.04,0.05,0.08,0.90); border.color: study.accentTwo; border.width: 1 }
            Text { x: 30; y: 28; text: "WINDOW FIELD"; color: study.accent; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.7 }
            Repeater { model: study.apps; delegate: Item { required property var modelData; required property int index; property int itemIndex: index; property int col: itemIndex % 2; property int row: Math.floor(itemIndex / 2); x: 30 + col * ((parent.width - 90) / 2); y: 74 + row * 138; width: (parent.width - 120) / 2; height: 110; Rectangle { anchors.fill: parent; color: itemIndex === 0 ? Qt.rgba(0.62,0.85,0.82,0.16) : Qt.rgba(1,1,1,0.045); border.color: itemIndex === 0 ? study.accent : Qt.rgba(1,1,1,0.14); border.width: 1 } Local.AppIcon { x: 20; y: 18; size: 34; iconName: modelData.icon; desktopId: modelData.desktopId; fallback: modelData.glyph } Text { x: 68; y: 18; text: modelData.name; color: study.ink; font.family: study.bodyFace; font.pixelSize: 15; font.bold: true } Text { x: 68; y: 45; text: modelData.detail; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10 } Text { x: 20; y: 82; text: itemIndex === 0 ? "FOCUSED" : "OPEN  ·  WORKSPACE 0"; color: itemIndex === 0 ? study.accent : study.inkSoft; font.family: study.monoFace; font.pixelSize: 9; font.letterSpacing: 1.0 } } }
        }

        Rectangle { visible: study.launcherOpen; x: 388; y: 126; width: 680; height: 204; color: Qt.rgba(0.04,0.07,0.09,0.98); border.color: study.accent; border.width: 1 }
        Text { visible: study.launcherOpen; x: 420; y: 158; text: "FIND"; color: study.ink; font.family: study.displayFace; font.pixelSize: 38; font.bold: true }
        Text { visible: study.launcherOpen; x: 420; y: 208; text: "Search apps, windows and useful actions"; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 14 }
        Rectangle { visible: study.launcherOpen; x: 420; y: 245; width: 600; height: 46; color: Qt.rgba(1,1,1,0.08); border.color: study.accentTwo; border.width: 1 }
        Text { visible: study.launcherOpen; x: 442; y: 258; text: "⌕  Start typing"; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 15 }

        Rectangle { visible: study.controlsOpen; x: parent.width - 500; y: 104; width: 410; height: 500; color: Qt.rgba(0.04,0.07,0.09,0.98); border.color: study.accentTwo; border.width: 1 }
        Text { visible: study.controlsOpen; x: parent.width - 466; y: 138; text: "MIX"; color: study.ink; font.family: study.displayFace; font.pixelSize: 35; font.bold: true }
        Text { visible: study.controlsOpen; x: parent.width - 466; y: 186; text: "A small instrument for the room"; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 14 }
        Text { visible: study.controlsOpen; x: parent.width - 466; y: 246; text: "OUTPUT"; color: study.accent; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.6 }
        Rectangle { visible: study.controlsOpen; x: parent.width - 466; y: 274; width: 330; height: 5; color: Qt.rgba(1,1,1,0.16) }
        Rectangle { visible: study.controlsOpen; x: parent.width - 466; y: 274; width: 220; height: 5; color: study.accent }
        Text { visible: study.controlsOpen; x: parent.width - 466; y: 300; text: "68%"; color: study.ink; font.family: study.monoFace; font.pixelSize: 24; font.bold: true }
        Text { visible: study.controlsOpen; x: parent.width - 466; y: 372; text: "MICROPHONE          READY\nNOTIFICATIONS       QUIET\nSESSION             UNLOCKED"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 11; lineHeight: 1.8 }

        Rectangle {
            id: orreryDock
            x: parent.width - 126; y: 184; width: 68; height: 520
            color: Qt.rgba(0.04,0.07,0.09,0.88); border.color: Qt.rgba(0.62,0.85,0.82,0.38); border.width: 1
        }
        Column { x: orreryDock.x + 14; y: orreryDock.y + 20; spacing: 16; Repeater { model: study.apps; delegate: Item { required property var modelData; required property int index; property int itemIndex: index; width: 40; height: 58; Local.AppIcon { anchors.horizontalCenter: parent.horizontalCenter; size: 38; iconName: modelData.icon; desktopId: modelData.desktopId; fallback: modelData.glyph } Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 18; height: 2; color: itemIndex === 0 ? study.accent : Qt.rgba(1,1,1,0.20) } MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: study.hovered = modelData.name } } } }
    }

    // ──────────────────────────────────────────────────────────── MARGIN
    Item {
        id: margin
        anchors.fill: parent
        visible: mode === "margin"

        // A paper-like index runs along the upper edge; the functional dock
        // sits on the right so the centre remains a working surface.
        Rectangle { x: 34; y: 22; width: parent.width - 68; height: 40; color: Qt.rgba(1,0.98,0.94,0.88); border.color: Qt.rgba(0.12,0.09,0.10,0.25); border.width: 1 }
        Rectangle { x: 34; y: 22; width: 220; height: 3; color: study.accent }
        Text { x: 58; y: 34; text: "AFTER HOURS  /  WORKING EDITION"; color: study.ink; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.4 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 35; text: "01   02   03   04   05"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 11 }
        Text { anchors.right: parent.right; anchors.rightMargin: 58; y: 34; text: "20:01   ·   WED 09"; color: study.ink; font.family: study.monoFace; font.pixelSize: 11 }

        Text { x: 82; y: 156; text: secondary ? "A SECOND PAGE" : "THE DESK, UNFOLDED"; color: study.accent; font.family: study.monoFace; font.pixelSize: 11; font.letterSpacing: 2.0 }
        Text { x: 76; y: 185; text: secondary ? "quiet tools" : "Room for thought"; color: study.ink; font.family: study.displayFace; font.pixelSize: 56; font.bold: true }
        Text { x: 84; y: 260; text: secondary ? "Audio / files / browser" : "A calm surface for the ordinary things."; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 16 }
        Rectangle { x: 84; y: 302; width: 120; height: 2; color: study.accent }
        Text { x: 84; y: 326; text: study.clickHint(); color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.0 }

        Rectangle { x: 74; y: 412; width: 680; height: 270; color: Qt.rgba(1,0.98,0.94,0.78); border.color: Qt.rgba(0.12,0.09,0.10,0.25); border.width: 1 }
        Text { x: 108; y: 446; text: "FIELD NOTES"; color: study.accent; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.8 }
        Text { x: 108; y: 486; text: "The useful part is what\nremains easy to return to."; color: study.ink; font.family: study.displayFace; font.pixelSize: 30; font.bold: true; lineHeight: 1.2 }
        Text { x: 110; y: 594; text: "OPEN  /  TERMINAL     FIND  /  APPS     READ  /  NOTES"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 0.9 }

        Rectangle { x: parent.width - 142; y: 128; width: 72; height: 572; color: Qt.rgba(0.98,0.94,0.88,0.92); border.color: Qt.rgba(0.12,0.09,0.10,0.25); border.width: 1 }
        Column { x: parent.width - 126; y: 152; spacing: 18; Repeater { model: study.apps; delegate: Item { required property var modelData; required property int index; property int itemIndex: index; width: 40; height: 52; Local.AppIcon { anchors.horizontalCenter: parent.horizontalCenter; size: 36; iconName: modelData.icon; desktopId: modelData.desktopId; fallback: modelData.glyph; foreground: study.ink } Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 16; height: 2; color: itemIndex === 0 ? study.accent : Qt.rgba(0.12,0.09,0.10,0.24) } } } }
        Text { x: parent.width - 126; y: 648; text: "⌘"; color: study.ink; font.family: study.monoFace; font.pixelSize: 18 }

        Item {
            visible: study.appsOpen
            anchors.fill: parent
            Rectangle { x: 790; y: 122; width: parent.width - 950; height: 550; color: Qt.rgba(0.99,0.96,0.91,0.96); border.color: study.accent; border.width: 1 }
            Text { x: 824; y: 154; text: "WINDOWS"; color: study.ink; font.family: study.monoFace; font.pixelSize: 10; font.letterSpacing: 1.8 }
            Repeater { model: study.apps; delegate: Item { required property var modelData; required property int index; property int itemIndex: index; x: 824; y: 198 + itemIndex * 92; width: parent.width - 1018; height: 70; Rectangle { anchors.fill: parent; color: itemIndex === 0 ? "#E6D7CC" : "#F6EDE3"; border.color: itemIndex === 0 ? study.accent : "#D4C4BB"; border.width: 1 } Local.AppIcon { x: 18; y: 17; size: 34; iconName: modelData.icon; desktopId: modelData.desktopId; fallback: modelData.glyph; foreground: study.ink } Text { x: 66; y: 16; text: modelData.name; color: study.ink; font.family: study.bodyFace; font.pixelSize: 14; font.bold: true } Text { x: 66; y: 42; text: modelData.detail + (itemIndex === 0 ? "  ·  focused" : "  ·  workspace 02"); color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 9 } } }
        }

        Rectangle { visible: study.launcherOpen; x: 270; y: 112; width: 620; height: 510; color: "#FFF9F2"; border.color: study.accent; border.width: 1 }
        Text { visible: study.launcherOpen; x: 304; y: 150; text: "INDEX"; color: study.ink; font.family: study.displayFace; font.pixelSize: 38; font.bold: true }
        Text { visible: study.launcherOpen; x: 308; y: 200; text: "Find an application or a useful action"; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 14 }
        Rectangle { visible: study.launcherOpen; x: 304; y: 240; width: 550; height: 48; color: "#EEE0D5"; border.color: study.accent; border.width: 1 }
        Text { visible: study.launcherOpen; x: 326; y: 254; text: "⌕   Search"; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 15 }
        Column { visible: study.launcherOpen; x: 304; y: 330; spacing: 9; Repeater { model: study.apps; delegate: Row { required property var modelData; spacing: 14; Local.AppIcon { size: 30; iconName: modelData.icon; desktopId: modelData.desktopId; fallback: modelData.glyph; foreground: study.ink } Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.name + "   " + modelData.detail; color: study.ink; font.family: study.bodyFace; font.pixelSize: 15 } } } }

        Rectangle { visible: study.controlsOpen; x: parent.width - 570; y: 116; width: 430; height: 430; color: "#FFF9F2"; border.color: study.accent; border.width: 1 }
        Text { visible: study.controlsOpen; x: parent.width - 536; y: 150; text: "ROOM"; color: study.ink; font.family: study.displayFace; font.pixelSize: 34; font.bold: true }
        Text { visible: study.controlsOpen; x: parent.width - 536; y: 196; text: "controls that stay close to the work"; color: study.inkSoft; font.family: study.bodyFace; font.pixelSize: 13 }
        Text { visible: study.controlsOpen; x: parent.width - 536; y: 260; text: "VOLUME    68%\nMIC        READY\nATTENTION  QUIET\nSESSION    UNLOCKED"; color: study.ink; font.family: study.monoFace; font.pixelSize: 12; lineHeight: 1.85 }
        Rectangle { visible: study.controlsOpen; x: parent.width - 536; y: 408; width: 330; height: 2; color: study.accent }
        Text { visible: study.controlsOpen; x: parent.width - 536; y: 432; text: "ESC  CLOSE"; color: study.inkSoft; font.family: study.monoFace; font.pixelSize: 10 }
    }

    // A small, shared interaction legend keeps these prototypes testable and
    // makes the visual comparison honest: this is a visual study, not a live
    // compositor surface pretending to be one.
    Rectangle {
        x: 34; y: parent.height - 42; width: 270; height: 20
        color: mode === "margin" ? Qt.rgba(1,0.98,0.94,0.72) : Qt.rgba(0.04,0.03,0.06,0.72)
    }
    Text {
        x: 46; y: parent.height - 36
        text: "SYNTHETIC STUDY  ·  " + study.hovered
        color: mode === "margin" ? study.inkSoft : study.inkSoft
        font.family: study.monoFace; font.pixelSize: 9; font.letterSpacing: 0.9
    }

    Row {
        anchors.right: parent.right; anchors.rightMargin: 34; y: parent.height - 48; spacing: 10
        Repeater {
            model: ["OPEN", "CONTROLS", "APPS"]
            delegate: Rectangle {
                required property string modelData
                width: modelData === "CONTROLS" ? 94 : 70; height: 24
                color: mode === "margin" ? Qt.rgba(1,0.98,0.94,0.82) : Qt.rgba(0.04,0.03,0.06,0.78)
                border.color: study.accent; border.width: 1
                Text { anchors.centerIn: parent; text: modelData; color: study.ink; font.family: study.monoFace; font.pixelSize: 9; font.letterSpacing: 0.8 }
                MouseArea { anchors.fill: parent; onClicked: study.openScenario(modelData === "OPEN" ? "launcher" : modelData === "CONTROLS" ? "controls" : "apps") }
            }
        }
    }
}
