import QtQuick
import QtQuick.Controls

Row {
    id: control

    property var theme
    property var values: []
    property string current: values.length ? values[0] : ""
    property color accent: theme ? theme.accent : "#FF956C"
    spacing: 0

    Repeater {
        model: control.values
        delegate: Button {
            id: segment
            required property string modelData
            text: modelData
            checkable: true
            checked: control.current === modelData
            implicitHeight: 34
            implicitWidth: Math.max(76, contentItem.implicitWidth + 24)
            padding: 0
            onClicked: control.current = modelData
            background: Rectangle {
                color: segment.checked ? control.accent : "transparent"
                border.color: segment.checked ? control.accent : (control.theme ? control.theme.line : "#F5EBF233")
                border.width: 1
                Rectangle { width: parent.width; height: 2; anchors.bottom: parent.bottom; color: control.theme ? control.theme.inkDeep : "#120E1D"; visible: segment.checked }
            }
            contentItem: Text {
                text: parent.text
                color: segment.checked ? (control.theme ? control.theme.inkDeep : "#120E1D") : (control.theme ? control.theme.ink : "#F5EBF2")
                font.family: control.theme ? control.theme.displayFont : "Noto Sans"
                font.pixelSize: 11
                font.bold: segment.checked
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
