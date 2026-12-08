import QtQuick
import QtQuick.Controls

Button {
    id: control

    property string tone: "quiet"
    property string marker: ""
    property color accent: theme ? theme.accent : "#FF956C"
    property var theme
    property bool editorial: true

    implicitHeight: 40
    implicitWidth: Math.max(104, contentItem.implicitWidth + 32)
    padding: 0
    hoverEnabled: true

    background: Item {
        Rectangle {
            anchors.fill: parent
            color: control.tone === "primary" ? control.accent
                 : control.tone === "selected" ? (control.theme ? control.theme.panelRaised : "#37234F")
                 : control.down ? (control.theme ? control.theme.panelRaised : "#37234F")
                 : "transparent"
            border.color: control.tone === "primary" ? control.accent
                        : control.activeFocus ? control.accent
                        : control.hovered ? (control.theme ? control.theme.hairline : "#F5EBF2")
                        : (control.theme ? control.theme.line : "#F5EBF233")
            border.width: control.activeFocus || control.hovered || control.tone === "selected" ? 1 : 0
        }
        Rectangle {
            width: control.tone === "primary" || control.tone === "selected" ? 4 : 2
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            color: control.tone === "primary" ? (control.theme ? control.theme.inkDeep : "#120E1D") : control.accent
            visible: control.editorial
        }
        Rectangle {
            width: 10
            height: 1
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            color: control.accent
            visible: control.hovered || control.activeFocus
        }
    }

    contentItem: Row {
        spacing: 9
        leftPadding: 14
        rightPadding: 14
        anchors.verticalCenter: parent.verticalCenter
        Text {
            text: control.marker
            color: control.tone === "primary" ? (control.theme ? control.theme.inkDeep : "#120E1D") : control.accent
            font.family: control.theme ? control.theme.displayFont : "Noto Sans"
            font.pixelSize: 12
            font.bold: true
            visible: control.marker.length > 0
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: control.text
            color: control.tone === "primary" ? (control.theme ? control.theme.inkDeep : "#120E1D") : (control.theme ? control.theme.ink : "#F5EBF2")
            opacity: control.enabled ? 1 : 0.42
            font.family: control.theme ? control.theme.displayFont : "Noto Sans"
            font.pixelSize: 12
            font.bold: control.tone === "primary" || control.tone === "selected"
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
