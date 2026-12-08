import QtQuick
import QtQuick.Controls

Slider {
    id: control

    property var theme
    property string label: ""
    property color accent: theme ? theme.accent : "#FF956C"
    implicitHeight: 42
    padding: 0
    from: 0
    to: 1

    background: Item {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: 8
        Rectangle { anchors.fill: parent; color: control.theme ? control.theme.darkPlum : "#261B32"; height: 5 }
        Rectangle { width: parent.width * control.visualPosition; height: 5; color: control.accent }
        Rectangle { width: 1; height: 12; x: parent.width * control.visualPosition; y: -3; color: control.theme ? control.theme.paper : "#F5EBF2" }
    }
    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: 12
        height: 25
        color: control.theme ? control.theme.paper : "#F5EBF2"
        border.color: control.accent
        border.width: 2
    }
}
