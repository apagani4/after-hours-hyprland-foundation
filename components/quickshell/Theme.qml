import QtQuick

QtObject {
    readonly property color plum: "#191224"
    readonly property color aubergine: "#37234F"
    readonly property color violet: "#8355BA"
    readonly property color rose: "#D75B9E"
    readonly property color coral: "#FF956C"
    readonly property color gold: "#F9DB9B"
    readonly property color paper: "#F5EBF2"

    // Counterpoint supplies the accent; Cinematic supplies the depth.
    readonly property color background: plum
    readonly property color panel: Qt.rgba(0.216, 0.137, 0.310, 0.86)
    readonly property color panelRaised: Qt.rgba(0.520, 0.333, 0.729, 0.18)
    readonly property color line: Qt.rgba(0.961, 0.922, 0.949, 0.18)
    readonly property color ink: paper
    readonly property color muted: Qt.rgba(0.961, 0.922, 0.949, 0.62)
    readonly property color accent: coral
    readonly property color accentAlt: rose
    readonly property color glow: gold

    readonly property int barHeight: 52
    readonly property int edge: 12
    readonly property int radius: 12
    readonly property int contentGap: 10
}
