import QtQuick

// Night Assembly tokens. This is intentionally a separate vocabulary from
// Theme.qml: the study is a reversible visual direction, not a promotion of
// the current shell palette.
QtObject {
    readonly property color ink: "#F8F0E7"
    readonly property color inkSoft: "#C9BDB5"
    readonly property color inkFaint: "#958981"
    readonly property color night: "#111018"
    readonly property color nightRaised: "#1C1922"
    readonly property color nightWarm: "#2A2026"
    readonly property color paper: "#F4EBDD"
    readonly property color paperInk: "#292128"
    readonly property color paperSoft: "#6E5D5C"
    readonly property color amber: "#E2B477"
    readonly property color apricot: "#D98870"
    readonly property color mineral: "#93C0BA"
    readonly property color plum: "#6C4C68"
    readonly property color rule: Qt.rgba(0.98, 0.93, 0.87, 0.24)
    readonly property color ruleDark: Qt.rgba(0.12, 0.09, 0.12, 0.20)
    readonly property color glass: Qt.rgba(0.075, 0.06, 0.09, 0.90)
    readonly property color glassLight: Qt.rgba(0.98, 0.93, 0.87, 0.90)
    readonly property string displayFace: "Noto Serif Display"
    readonly property string bodyFace: "Noto Sans"
    readonly property string monoFace: "Noto Sans Mono"
    readonly property int railHeight: 44
    readonly property int dockIcon: 52
    readonly property int gutter: 18
}
