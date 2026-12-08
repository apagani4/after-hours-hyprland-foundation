import QtQuick
import QtQuick.Controls

TextField {
    id: control

    property var theme
    property color accent: theme ? theme.accent : "#FF956C"
    placeholderText: "Search"
    implicitHeight: 48
    leftPadding: 42
    rightPadding: 18
    color: theme ? theme.ink : "#F5EBF2"
    placeholderTextColor: theme ? theme.muted : "#F5EBF2AA"
    font.family: theme ? theme.displayFont : "Noto Sans"
    font.pixelSize: 16
    selectionColor: accent
    selectedTextColor: theme ? theme.inkDeep : "#120E1D"

    background: Rectangle {
        color: theme ? theme.darkPlum : "#261B32"
        border.color: control.activeFocus ? control.accent : (theme ? theme.line : "#F5EBF233")
        border.width: control.activeFocus ? 2 : 1
        Rectangle { x: 16; y: 17; width: 11; height: 11; radius: 6; color: "transparent"; border.color: control.accent; border.width: 2 }
        Rectangle { x: 27; y: 28; width: 6; height: 2; rotation: 45; color: control.accent }
    }
}
