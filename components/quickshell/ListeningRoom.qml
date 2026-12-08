import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "./ui" as Ui

Item {
    id: room

    required property var shell
    required property var theme
    property var player: shell.mediaPlayer
    property bool hasPlayer: !!player
    property real positionRatio: hasPlayer && player.length > 0
        ? Math.max(0, Math.min(1, player.position / player.length)) : 0

    function formatTime(value) {
        var seconds = Math.max(0, Math.floor(Number(value) || 0))
        var minutes = Math.floor(seconds / 60)
        var remainder = seconds % 60
        return minutes + ":" + String(remainder).padStart(2, "0")
    }

    focus: true
    Keys.onEscapePressed: function(event) {
        room.shell.closeOverlays()
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        // Keep private application content behind the listening surface
        // unreadable. The artwork lives inside the room, not in a translucent
        // diagnostic veil.
        color: theme.plum
        MouseArea { anchors.fill: parent; onClicked: room.shell.closeOverlays() }
    }

    Item {
        id: stage
        anchors.centerIn: parent
        width: Math.min(1120, parent.width - 96)
        height: Math.min(680, parent.height - 112)

        Text {
            x: 0
            y: 0
            text: "LISTENING ROOM"
            color: theme.paper
            font.family: theme.displayFont
            font.pixelSize: 24
            font.bold: true
            font.letterSpacing: 1.8
        }
        Text {
            anchors.right: stage.right
            y: 8
            text: hasPlayer ? "LIVE MPRIS" : "NO MEDIA SESSION"
            color: hasPlayer ? theme.accent : theme.muted
            font.family: theme.numericFont
            font.pixelSize: 10
            font.letterSpacing: 1.2
        }
        Rectangle { x: 0; y: 48; width: stage.width; height: 1; color: theme.line }

        Item {
            id: sleeve
            x: 0
            y: 92
            width: Math.min(390, stage.width * 0.38)
            height: width

            Rectangle {
                anchors.fill: parent
                color: theme.darkPlum
                border.color: theme.line
                border.width: 1
                clip: true
            }
            Image {
                id: artImage
                anchors.fill: parent
                anchors.margins: 16
                source: hasPlayer ? player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                visible: status === Image.Ready
            }
            Canvas {
                anchors.fill: parent
                visible: !hasPlayer || player.trackArtUrl.length === 0 || artImage.status !== Image.Ready
                property real drift: shell.audioPeak
                onDriftChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    var cx = width * 0.48
                    var cy = height * 0.52
                    var max = Math.min(width, height) * 0.40
                    for (var i = 0; i < 7; ++i) {
                        ctx.beginPath()
                        ctx.arc(cx, cy, max - i * 19 + drift * 10, 0, Math.PI * 2)
                        ctx.lineWidth = i === 0 ? 8 : 1
                        ctx.strokeStyle = i % 2 === 0 ? theme.accent : theme.accentAlt
                        ctx.globalAlpha = i === 0 ? 0.48 : 0.24
                        ctx.stroke()
                    }
                    ctx.beginPath()
                    ctx.arc(cx, cy, 36 + drift * 12, 0, Math.PI * 2)
                    ctx.fillStyle = theme.paper
                    ctx.globalAlpha = 0.82
                    ctx.fill()
                    ctx.fillStyle = theme.inkDeep
                    ctx.globalAlpha = 1
                    ctx.font = "bold 12px sans-serif"
                    ctx.textAlign = "center"
                    ctx.fillText("AH", cx, cy + 4)
                }
            }
            Rectangle { x: 16; y: 16; width: 42; height: 4; color: theme.accent; rotation: -5 }
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                text: hasPlayer ? (player.trackAlbum || "UNTITLED PRESSING").toUpperCase() : "EMPTY GROOVE"
                color: theme.paper
                font.family: theme.numericFont
                font.pixelSize: 10
                font.letterSpacing: 1
                elide: Text.ElideRight
                width: parent.width - 36
            }
        }

        Item {
            id: copy
            x: sleeve.x + sleeve.width + 62
            y: 86
            width: stage.width - x
            height: sleeve.height + 70

            Text { text: hasPlayer ? (player.trackArtist || player.identity || "UNKNOWN ARTIST") : "NO ACTIVE PLAYER"; color: theme.accent; font.family: theme.numericFont; font.pixelSize: 11; font.letterSpacing: 1.5; elide: Text.ElideRight; width: parent.width }
            Text {
                y: 32
                text: hasPlayer ? (player.trackTitle || "Untitled track") : "The room is ready when sound arrives."
                color: theme.paper
                font.family: theme.displayFont
                font.pixelSize: Math.min(42, Math.max(28, stage.width / 27))
                font.bold: true
                wrapMode: Text.WordWrap
                width: parent.width * 0.77
            }
            Text {
                y: 132
                text: hasPlayer ? (player.trackAlbum || "Single") + "  /  " + (player.identity || "MPRIS") : "Listening Room uses only real MPRIS state."
                color: theme.muted
                font.family: theme.bodyFont
                font.pixelSize: 13
                elide: Text.ElideRight
                width: parent.width * 0.77
            }
            AHSonicField {
                x: parent.width * 0.73
                y: 16
                width: parent.width * 0.27
                height: 190
                shell: room.shell
                theme: room.theme
                active: room.shell.audioAnalysisActive
                opacity: 0.9
            }

            Rectangle { y: 188; width: parent.width; height: 1; color: theme.line }
            RowLayout {
                y: 210
                width: parent.width
                Text { text: hasPlayer ? room.formatTime(player.position) : "0:00"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
                Ui.AHSlider {
                    id: positionSlider
                    theme: room.theme
                    Layout.fillWidth: true
                    enabled: hasPlayer && player.positionSupported && player.canSeek
                    value: room.positionRatio
                    onMoved: if (room.hasPlayer) room.shell.seekMedia(room.player, value * room.player.length)
                }
                Text { text: hasPlayer ? room.formatTime(player.length) : "0:00"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 11 }
            }

            Row {
                y: 270
                spacing: 10
                Ui.AHIconButton {
                    theme: room.theme
                    glyph: "↶"
                    hint: "Previous track"
                    enabled: hasPlayer && player.canGoPrevious
                    onClicked: room.shell.previousMedia(room.player)
                }
                Ui.AHIconButton {
                    theme: room.theme
                    glyph: hasPlayer && player.isPlaying ? "Ⅱ" : "▶"
                    hint: hasPlayer && player.isPlaying ? "Pause" : "Play"
                    enabled: hasPlayer && player.canTogglePlaying
                    onClicked: room.shell.toggleMedia(room.player)
                }
                Ui.AHIconButton {
                    theme: room.theme
                    glyph: "↷"
                    hint: "Next track"
                    enabled: hasPlayer && player.canGoNext
                    onClicked: room.shell.nextMedia(room.player)
                }
                Ui.AHButton {
                    theme: room.theme
                    text: hasPlayer && player.isPlaying ? "PLAYING" : "PAUSED"
                    marker: "·"
                    enabled: hasPlayer
                    tone: hasPlayer && player.isPlaying ? "selected" : "quiet"
                    onClicked: room.shell.toggleMedia(room.player)
                }
            }
        }

        Column {
            x: 0
            y: stage.height - 82
            width: stage.width
            spacing: 10
            Text { text: "PLAYERS"; color: theme.muted; font.family: theme.numericFont; font.pixelSize: 10; font.letterSpacing: 1.2 }
            Row {
                spacing: 6
                Repeater {
                    model: room.shell.mediaPlayers
                    delegate: Ui.AHButton {
                        required property var modelData
                        theme: room.theme
                        text: modelData.identity || "MPRIS PLAYER"
                        tone: room.player && room.player.dbusName === modelData.dbusName ? "selected" : "quiet"
                        onClicked: room.shell.selectMediaPlayer(modelData)
                    }
                }
                Text { visible: room.shell.mediaPlayers.length === 0; text: "No MPRIS players detected"; color: theme.muted; font.family: theme.bodyFont; font.pixelSize: 12 }
            }
        }

        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: "ESC  CLOSE"
            color: theme.muted
            font.family: theme.numericFont
            font.pixelSize: 10
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: room.visible && room.hasPlayer && room.player.isPlaying && room.player.positionSupported
        onTriggered: room.player.positionChanged()
    }
}
