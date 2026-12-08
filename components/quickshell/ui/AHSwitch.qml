import QtQuick
import QtQuick.Controls

Switch {
    id: control

    property var theme
    property color accent: theme ? theme.accent : "#FF956C"
    implicitWidth: 50
    implicitHeight: 28
    padding: 0

    indicator: Item {
        width: 42
        height: 22
        anchors.verticalCenter: parent.verticalCenter
        Rectangle { anchors.fill: parent; color: control.checked ? control.accent : "transparent"; border.color: control.checked ? control.accent : (control.theme ? control.theme.line : "#F5EBF233"); border.width: 1 }
        Rectangle { width: 12; height: 12; x: control.checked ? 25 : 5; y: 4; color: control.checked ? (control.theme ? control.theme.inkDeep : "#120E1D") : (control.theme ? control.theme.muted : "#F5EBF2"); Behavior on x { NumberAnimation { duration: control.theme ? control.theme.motionDuration : 150 } } }
    }
    contentItem: Item { }
}
