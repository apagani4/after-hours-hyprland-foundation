import QtQuick

QtObject {
    property var preferences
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

    readonly property string paletteName: preferences ? preferences.palette : "after-hours"
    readonly property string accentName: preferences ? preferences.accentName : "coral"
    readonly property real surfaceOpacity: preferences ? preferences.surfaceOpacity : 0.92

    // Phase 05 treats the desktop as a field: the shell is a compact
    // instrument line and the atmosphere belongs to the background and the
    // applications, not to a stack of permanent cards.
    readonly property color background: paletteName === "paper-night" ? "#21191F" : plum
    readonly property color panel: paletteName === "paper-night"
        ? Qt.rgba(0.17, 0.12, 0.14, surfaceOpacity)
        : Qt.rgba(0.071, 0.055, 0.114, surfaceOpacity)
    readonly property color panelRaised: paletteName === "paper-night"
        ? Qt.rgba(0.31, 0.20, 0.19, Math.min(0.98, surfaceOpacity + 0.04))
        : Qt.rgba(0.216, 0.137, 0.310, Math.min(0.98, surfaceOpacity + 0.04))
    readonly property color line: paletteName === "paper-night"
        ? Qt.rgba(0.98, 0.91, 0.84, 0.22)
        : Qt.rgba(0.961, 0.922, 0.949, 0.20)
    readonly property color hairline: paletteName === "paper-night"
        ? Qt.rgba(0.98, 0.91, 0.84, 0.42)
        : Qt.rgba(0.961, 0.922, 0.949, 0.38)
    readonly property color ink: paletteName === "paper-night" ? "#FFF1E4" : paper
    readonly property color muted: paletteName === "paper-night"
        ? Qt.rgba(1.0, 0.93, 0.86, 0.78)
        : Qt.rgba(0.961, 0.922, 0.949, 0.78)
    readonly property color accent: accentName === "rose" ? rose
        : accentName === "gold" ? gold
        : accentName === "violet" ? violet : coral
    readonly property color accentAlt: accentName === "gold" ? coral : rose
    readonly property color glow: accentName === "violet" ? gold : gold

    // Typography is a structural token: interface labels, numeric readouts
    // and symbols should not accidentally collapse into one generic Qt face.
    // These names remain portable; Qt resolves to the closest installed face.
    readonly property string displayFont: "Noto Sans"
    readonly property string bodyFont: "Noto Sans"
    readonly property string numericFont: "Noto Sans Mono"
    readonly property string iconFont: "Noto Sans"

    readonly property int barHeight: preferences ? preferences.barHeight : 64
    readonly property int barInsetTop: preferences ? preferences.barInsetTop : 6
    readonly property int barInsetX: 20
    readonly property int barContentHeight: barHeight - (barInsetTop * 2)
    readonly property int railWidth: 74
    readonly property int edge: 16
    readonly property int radius: 2
    readonly property int contentGap: 12
    readonly property int sectionGap: 22
    readonly property int controlHeight: 40
    readonly property int labelSize: 12
    readonly property int bodySize: 14
    readonly property int titleSize: 20
    readonly property bool motionEnabled: preferences ? preferences.motion && !preferences.reducedMotion : true
    readonly property int motionDuration: motionEnabled && preferences
        ? Math.round(150 * preferences.motionScale) : 0
    // Layer-shell compositing makes this visually stronger than the nominal
    // alpha suggests; keep the veil deliberately light so the environment
    // remains present while an overlay is open.
    readonly property color overlayDim: Qt.rgba(0.071, 0.055, 0.114, 0.06)
}
