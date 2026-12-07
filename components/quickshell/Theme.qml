import QtQuick

QtObject {
    // Shared design tokens. Components should express hierarchy with these
    // roles instead of inventing a new surface for every module.
    readonly property color inkDeep: "#120E1D"
    readonly property color plum: "#191224"
    readonly property color darkPlum: "#261B32"
    readonly property color aubergine: "#37234F"
    readonly property color violet: "#8355BA"
    readonly property color rose: "#D75B9E"
    readonly property color coral: "#FF956C"
    readonly property color gold: "#F9DB9B"
    readonly property color paper: "#F5EBF2"

    // The selected study uses editorial rhythm over cinematic depth. Surfaces
    // are reserved for bounded tasks; the desktop bar itself stays open.
    readonly property color background: plum
    readonly property color panel: Qt.rgba(0.071, 0.055, 0.114, 0.94)
    readonly property color panelRaised: Qt.rgba(0.216, 0.137, 0.310, 0.92)
    readonly property color line: Qt.rgba(0.961, 0.922, 0.949, 0.22)
    readonly property color hairline: Qt.rgba(0.961, 0.922, 0.949, 0.34)
    readonly property color ink: paper
    readonly property color muted: Qt.rgba(0.961, 0.922, 0.949, 0.68)
    readonly property color accent: coral
    readonly property color accentAlt: rose
    readonly property color glow: gold

    readonly property int barHeight: 48
    readonly property int railWidth: 74
    readonly property int edge: 16
    readonly property int radius: 8
    readonly property int contentGap: 12
    readonly property int labelSize: 10
    readonly property int bodySize: 12
    readonly property int titleSize: 16
}
