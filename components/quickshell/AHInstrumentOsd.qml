import QtQuick

Item {
    id: osd

    required property var shell
    required property var theme

    width: 388
    height: 132
    opacity: shell.osdVisible ? 1 : 0
    scale: shell.osdVisible ? 1 : 0.96

    Behavior on opacity {
        enabled: theme.motionEnabled
        NumberAnimation { duration: theme.motionDuration; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
        enabled: theme.motionEnabled
        NumberAnimation { duration: theme.motionDuration; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: theme.inkDeep
        border.color: theme.line
        border.width: 1
    }

    // The OSD is an instrument plate, not a second control panel: one
    // readable value, one response trace and one reason for appearing.
    Canvas {
        id: dial
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        width: 84
        height: 84
        property real amount: Math.max(0, Math.min(1, osd.shell.osdValue))
        onAmountChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var cx = width / 2
            var cy = height / 2
            var radius = Math.min(width, height) * 0.36
            ctx.lineWidth = 2
            ctx.strokeStyle = osd.theme.line
            ctx.beginPath()
            ctx.arc(cx, cy, radius, Math.PI * 0.72, Math.PI * 2.28)
            ctx.stroke()
            ctx.strokeStyle = osd.theme.accent
            ctx.lineWidth = 4
            ctx.beginPath()
            ctx.arc(cx, cy, radius, Math.PI * 0.72,
                    Math.PI * (0.72 + 1.56 * amount))
            ctx.stroke()
            ctx.fillStyle = osd.theme.glow
            ctx.beginPath()
            ctx.arc(cx + Math.cos(Math.PI * (0.72 + 1.56 * amount)) * radius,
                    cy + Math.sin(Math.PI * (0.72 + 1.56 * amount)) * radius,
                    3, 0, Math.PI * 2)
            ctx.fill()
        }
    }

    Column {
        anchors.left: dial.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Row {
            spacing: 9
            Text {
                text: osd.shell.osdTitle
                color: osd.theme.paper
                font.family: osd.theme.numericFont
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1.2
            }
            Text {
                text: "RESPONSE"
                color: osd.theme.accentAlt
                font.family: osd.theme.numericFont
                font.pixelSize: 10
                font.letterSpacing: 1.0
            }
        }
        Row {
            spacing: 12
            Text {
                text: osd.shell.osdDisplayValue
                color: osd.theme.paper
                font.family: osd.theme.numericFont
                font.pixelSize: 30
                font.bold: true
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: osd.shell.osdDetail
                color: osd.theme.muted
                font.family: osd.theme.bodyFont
                font.pixelSize: 12
            }
        }
        Rectangle { width: parent.width; height: 1; color: osd.theme.line }
        Text {
            text: osd.shell.osdKind === "attention"
                  ? "SwayNC / attention is waiting"
                  : osd.shell.osdKind === "microphone"
                    ? "PipeWire / default input"
                    : "PipeWire / default output"
            color: osd.theme.muted
            font.family: osd.theme.bodyFont
            font.pixelSize: 11
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: 84
        height: 3
        color: theme.accent
    }
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        width: 36
        height: 3
        color: theme.glow
    }
}
