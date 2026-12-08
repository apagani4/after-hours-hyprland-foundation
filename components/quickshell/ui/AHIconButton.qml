import QtQuick
import QtQuick.Controls

Button {
    id: control

    property string glyph: "·"
    property string hint: ""
    property var theme
    property color accent: theme ? theme.accent : "#FF956C"

    implicitWidth: 42
    implicitHeight: 42
    padding: 0
    hoverEnabled: true
    display: AbstractButton.IconOnly

    background: Rectangle {
        color: control.down ? (control.theme ? control.theme.panelRaised : "#37234F") : "transparent"
        border.color: control.activeFocus || control.hovered ? control.accent : (control.theme ? control.theme.line : "#F5EBF233")
        border.width: control.activeFocus || control.hovered ? 1 : 0
    }
    contentItem: Text {
        text: control.glyph
        color: control.hovered || control.activeFocus ? control.accent : (control.theme ? control.theme.ink : "#F5EBF2")
        font.family: control.theme ? control.theme.iconFont : "Noto Sans"
        font.pixelSize: 20
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    ToolTip.visible: control.hovered && control.hint.length > 0
    ToolTip.text: control.hint
}
