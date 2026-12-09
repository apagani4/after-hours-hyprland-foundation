import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

// Isolated visual study. It intentionally contains synthetic labels and no
// compositor actions. Do not treat it as a functional shell component.
Item {
    id: study

    required property string mode
    property string assetRoot: Quickshell.env("AFTER_HOURS_ASSET_ROOT") || ""
    property color ink: "#F5EBF2"
    property color muted: "#B9AEBB"
    property color panel: "#17111F"
    property color plum: "#261B32"
    property color coral: "#FF956C"
    property color rose: "#D75B9E"
    property color gold: "#F9DB9B"

    function title() {
        if (mode === "atelier") return "ATELIER / A DESK IN LAYERS"
        if (mode === "signal") return "SIGNAL / A DESK IN MOTION"
        return "NIGHT PRESS / A DESK IN EDITION"
    }

    Rectangle {
        anchors.fill: parent
        color: "#120E1D"
    }
    Image {
        anchors.fill: parent
        source: study.assetRoot.length > 0 ? "file://" + study.assetRoot + "/pigment-room-right.png" : ""
        fillMode: Image.PreserveAspectCrop
        opacity: 0.48
        smooth: true
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.071, 0.055, 0.114, 0.50)
    }

    Text {
        x: study.mode === "atelier" ? 160 : 54
        y: 118
        text: study.title()
        color: study.ink
        font.family: "Noto Sans"
        font.pixelSize: 30
        font.bold: true
        font.letterSpacing: 0.6
    }
    Text {
        x: study.mode === "atelier" ? 164 : 58
        y: 158
        text: "STRUCTURAL STUDY  ·  SYNTHETIC PREVIEW"
        color: study.coral
        font.family: "Noto Sans Mono"
        font.pixelSize: 11
        font.letterSpacing: 1.8
    }

    // Print: a long, quiet orientation rail and a compact lower shelf.
    Item {
        visible: study.mode === "print"
        anchors.fill: parent
        Rectangle { x: 48; y: 32; width: 580; height: 54; color: study.panel; border.color: study.coral; border.width: 1 }
        Text { x: 70; y: 47; text: "01  02  03  04  05  06"; color: study.ink; font.family: "Noto Sans Mono"; font.pixelSize: 16; font.bold: true }
        Text { x: 70; y: 70; text: "WORKSPACES / ORIENTATION"; color: study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 9; font.letterSpacing: 1.5 }
        Rectangle { x: 660; y: 32; width: 430; height: 54; color: study.plum; border.color: study.gold; border.width: 1 }
        Text { x: 684; y: 47; text: "KITTY  /  TERMINAL"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 15; font.bold: true }
        Text { x: 684; y: 70; text: "FOCUSED WINDOW  ·  READY"; color: study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 9; font.letterSpacing: 1.1 }
        Rectangle { x: 1140; y: 32; width: 250; height: 54; color: study.panel; border.color: study.rose; border.width: 1 }
        Text { x: 1164; y: 46; text: "23:41"; color: study.ink; font.family: "Noto Sans Mono"; font.pixelSize: 23; font.bold: true }
        Text { x: 1166; y: 72; text: "WED 09 DEC"; color: study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 9; font.letterSpacing: 1.2 }

        Rectangle { x: 230; y: 735; width: 890; height: 76; color: study.panel; border.color: study.rose; border.width: 1 }
        Text { x: 260; y: 754; text: "APPLICATIONS"; color: study.coral; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.6 }
        Row { x: 260; y: 774; spacing: 38; Repeater { model: ["KITTY", "DOLPHIN", "FIREFOX", "ATLAS"]; delegate: Text { required property string modelData; text: modelData; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 14; font.bold: true } } }
        Rectangle { x: 230; y: 728; width: 96; height: 3; color: study.coral }
    }

    // Atelier: a vertical composition where the dock is a side instrument.
    Item {
        visible: study.mode === "atelier"
        anchors.fill: parent
        Rectangle { x: 44; y: 30; width: 96; height: 760; color: study.panel; border.color: study.rose; border.width: 1 }
        Text { x: 76; y: 58; text: "AH"; color: study.coral; font.family: "Noto Sans"; font.pixelSize: 24; font.bold: true; rotation: -90 }
        Column { x: 72; y: 250; spacing: 18; Repeater { model: ["01", "02", "03", "04", "05"]; delegate: Text { required property string modelData; text: modelData; color: modelData === "03" ? study.gold : study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 15; font.bold: modelData === "03" } } }
        Rectangle { x: 182; y: 242; width: 700; height: 360; color: Qt.rgba(0.09,0.06,0.13,0.86); border.color: study.gold; border.width: 1 }
        Text { x: 216; y: 286; text: "OPEN FIELD"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 42; font.bold: true }
        Text { x: 220; y: 342; text: "The desk stays quiet until there is something to attend to."; color: study.muted; font.family: "Noto Sans"; font.pixelSize: 15 }
        Rectangle { x: 220; y: 395; width: 320; height: 1; color: study.coral }
        Text { x: 220; y: 430; text: "CURRENTLY  /  03 WINDOWS"; color: study.coral; font.family: "Noto Sans Mono"; font.pixelSize: 11; font.letterSpacing: 1.3 }
        Text { x: 220; y: 470; text: "KITTY      DOLPHIN      FIREFOX"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 16; font.bold: true }
        Rectangle { x: 930; y: 242; width: 440; height: 360; color: study.plum; border.color: study.rose; border.width: 1 }
        Text { x: 966; y: 286; text: "LISTENING"; color: study.coral; font.family: "Noto Sans Mono"; font.pixelSize: 11; font.letterSpacing: 1.8 }
        Text { x: 966; y: 338; text: "QUIET / READY"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 26; font.bold: true }
        Text { x: 966; y: 374; text: "A surface can be useful\nwithout becoming a dashboard."; color: study.muted; font.family: "Noto Sans"; font.pixelSize: 14; lineHeight: 1.25 }
        Rectangle { x: 182; y: 670; width: 1188; height: 70; color: study.panel; border.color: study.coral; border.width: 1 }
        Text { x: 216; y: 695; text: "SEARCH"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 15; font.bold: true }
        Text { x: 860; y: 695; text: "AUDIO     STUDIO     HELP"; color: study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 11; font.letterSpacing: 1.2 }
    }

    // Signal: distributed islands that make the desktop feel lighter and
    // leave the wallpaper visible between functional moments.
    Item {
        visible: study.mode === "signal"
        anchors.fill: parent
        Rectangle { x: 48; y: 34; width: 300; height: 54; color: study.panel; border.color: study.coral; border.width: 1 }
        Text { x: 72; y: 48; text: "01  02  03  04"; color: study.ink; font.family: "Noto Sans Mono"; font.pixelSize: 15; font.bold: true }
        Text { x: 72; y: 70; text: "SPACES"; color: study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 9; font.letterSpacing: 1.6 }
        Rectangle { x: 516; y: 26; width: 516; height: 68; color: study.plum; border.color: study.gold; border.width: 1 }
        Text { x: 544; y: 45; text: "PLAYING / FOCUS / CONTEXT"; color: study.coral; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.4 }
        Text { x: 544; y: 66; text: "THE NIGHT HAS A RHYTHM"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 17; font.bold: true }
        Rectangle { x: 1190; y: 34; width: 200; height: 54; color: study.panel; border.color: study.rose; border.width: 1 }
        Text { x: 1220; y: 47; text: "23:41"; color: study.ink; font.family: "Noto Sans Mono"; font.pixelSize: 22; font.bold: true }
        Text { x: 1221; y: 71; text: "WED 09 DEC"; color: study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 9 }
        Text { x: 98; y: 330; text: "A QUIET DESK"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 52; font.bold: true; opacity: 0.93 }
        Text { x: 104; y: 402; text: "The open space is part of the composition.\nThe controls appear where attention already is."; color: study.muted; font.family: "Noto Sans"; font.pixelSize: 17; lineHeight: 1.35 }
        Rectangle { x: 104; y: 510; width: 170; height: 3; color: study.coral }
        Text { x: 104; y: 534; text: "FIELD / 01"; color: study.coral; font.family: "Noto Sans Mono"; font.pixelSize: 11; font.letterSpacing: 1.6 }
        Rectangle { x: 970; y: 650; width: 420; height: 92; color: study.panel; border.color: study.rose; border.width: 1 }
        Text { x: 1000; y: 676; text: "KITTY     DOLPHIN     FIREFOX"; color: study.ink; font.family: "Noto Sans"; font.pixelSize: 15; font.bold: true }
        Text { x: 1000; y: 710; text: "OPEN WINDOWS  ·  CLICK TO RETURN"; color: study.muted; font.family: "Noto Sans Mono"; font.pixelSize: 10; font.letterSpacing: 1.2 }
        Rectangle { x: 970; y: 742; width: 80; height: 3; color: study.coral }
    }
}
