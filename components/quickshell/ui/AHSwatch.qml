import QtQuick
import QtQuick.Controls

Button {
    id: control

    property var theme
    property color sample: "#FF956C"
    property string name: "coral"
    property bool selected: false
    implicitWidth: 82
    implicitHeight: 62
    padding: 0
    hoverEnabled: true

    background: Item {
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: control.selected || control.activeFocus ? control.sample : (control.theme ? control.theme.line : "#F5EBF233"); border.width: control.selected || control.activeFocus ? 2 : 1 }
        Rectangle { x: 8; y: 8; width: 30; height: 30; color: control.sample; border.color: control.theme ? control.theme.paper : "#F5EBF2"; border.width: 1 }
        Rectangle { x: 44; y: 8; width: 28; height: 1; color: control.sample; visible: control.hovered || control.selected }
    }
    contentItem: Text { text: control.name.toUpperCase(); color: control.theme ? control.theme.ink : "#F5EBF2"; font.family: control.theme ? control.theme.displayFont : "Noto Sans"; font.pixelSize: 10; anchors.left: parent.left; anchors.leftMargin: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 7 }
}
