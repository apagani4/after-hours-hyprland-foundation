import QtQuick

Canvas {
    id: sonic

    required property var shell
    required property var theme
    property bool active: true
    property real level: active && shell ? Math.max(0, Math.min(1, shell.audioPeak)) : 0
    property real phase: shell ? (shell.clockTick % 32) * 0.08 : 0
    property bool colorResponse: active && shell && shell.preferences
        ? shell.preferences.colorResponseEnabled : false
    property string visualizerStyle: shell && shell.preferences
        ? shell.preferences.visualizerStyle : "ribbons"

    onPhaseChanged: requestPaint()
    onColorResponseChanged: requestPaint()
    onVisualizerStyleChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    // PwNodePeakMonitor can publish changes at audio rate. Rendering every
    // signal would waste CPU without improving perception, so the visual
    // field samples the latest real peak at 30 Hz while it is visible.
    Timer {
        interval: 33
        repeat: true
        running: sonic.active
        onTriggered: sonic.requestPaint()
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        if (!active) return

        var cx = width * 0.50
        var cy = height * 0.52
        var radius = Math.min(width, height) * 0.25
        var energy = 0.16 + level * 0.72
        var primary = colorResponse && level > 0.55 ? theme.accentAlt : theme.accent
        var secondary = colorResponse && level > 0.78 ? theme.gold : theme.accentAlt

        ctx.save()
        ctx.translate(cx, cy)

        if (visualizerStyle === "quiet") {
            ctx.beginPath()
            ctx.arc(0, 0, radius + level * 14, 0, Math.PI * 2)
            ctx.lineWidth = 1.4 + level * 2.0
            ctx.strokeStyle = primary
            ctx.globalAlpha = 0.42 + level * 0.30
            ctx.stroke()
        } else if (visualizerStyle === "orbit") {
            for (var orbit = 0; orbit < 3; ++orbit) {
                ctx.save()
                ctx.rotate(phase * (orbit % 2 === 0 ? 1 : -0.75) + orbit * 0.8)
                ctx.scale(1.0, 0.46 + orbit * 0.12)
                ctx.beginPath()
                ctx.arc(0, 0, radius + orbit * 18 + level * (10 + orbit * 6), 0, Math.PI * 2)
                ctx.lineWidth = orbit === 0 ? 2.2 : 1.0
                ctx.strokeStyle = orbit === 1 ? secondary : primary
                ctx.globalAlpha = 0.36 - orbit * 0.07 + level * 0.25
                ctx.stroke()
                ctx.restore()
            }
        } else {
            for (var ring = 0; ring < 4; ++ring) {
                var ringRadius = radius + ring * Math.min(width, height) * 0.075
                var points = 72
                ctx.beginPath()
                for (var i = 0; i <= points; ++i) {
                    var angle = (Math.PI * 2 * i) / points
                    var breath = Math.sin(angle * (ring + 2) + phase + ring * 0.9)
                        * (3 + energy * 14)
                    var x = Math.cos(angle) * (ringRadius + breath)
                    var y = Math.sin(angle) * (ringRadius + breath * 0.72)
                    if (i === 0) ctx.moveTo(x, y)
                    else ctx.lineTo(x, y)
                }
                ctx.closePath()
                ctx.lineWidth = ring === 0 ? 2.4 : 1.0
                ctx.strokeStyle = ring % 2 === 0 ? primary : secondary
                ctx.globalAlpha = (0.32 - ring * 0.055) + level * 0.35
                ctx.stroke()
            }
        }

        ctx.beginPath()
        ctx.arc(0, 0, Math.max(2, 4 + level * 7), 0, Math.PI * 2)
        ctx.fillStyle = theme.paper
        ctx.globalAlpha = 0.75 + level * 0.2
        ctx.fill()
        ctx.restore()
    }
}
