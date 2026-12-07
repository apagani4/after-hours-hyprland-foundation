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

    // Phase 04 treats the desktop as a stage: the top band reserves real
    // space for the shell, while task surfaces remain bounded and quiet.
    readonly property color background: plum
    readonly property color panel: Qt.rgba(0.071, 0.055, 0.114, 0.97)
    readonly property color panelRaised: Qt.rgba(0.216, 0.137, 0.310, 0.96)
    readonly property color line: Qt.rgba(0.961, 0.922, 0.949, 0.26)
    readonly property color hairline: Qt.rgba(0.961, 0.922, 0.949, 0.46)
    readonly property color ink: paper
    readonly property color muted: Qt.rgba(0.961, 0.922, 0.949, 0.78)
    readonly property color accent: coral
    readonly property color accentAlt: rose
    readonly property color glow: gold

    readonly property int barHeight: 72
    readonly property int barInsetTop: 9
    readonly property int barInsetX: 24
    readonly property int barContentHeight: 57
    readonly property int railWidth: 74
    readonly property int edge: 16
    readonly property int radius: 4
    readonly property int contentGap: 12
    readonly property int labelSize: 11
    readonly property int bodySize: 13
    readonly property int titleSize: 18
    readonly property color overlayDim: Qt.rgba(0.071, 0.055, 0.114, 0.34)
}
