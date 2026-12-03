import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

// Recording indicator: a pill at the bottom centre that never takes keyboard focus,
// so Dikta still pastes into the window that was focused when recording started.
Window {
    id: overlay
    readonly property int barCount: 32
    property var levels: new Array(barCount).fill(0)

    width: 220
    height: 48
    color: "transparent"
    visible: backend.recording  // hide once at stop; showing it again for transcription read as a blink

    LayerShell.Window.scope: "dikta-overlay"
    LayerShell.Window.wantsToBeOnActiveScreen: true  // focused monitor, not Qt's primary screen
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorBottom
    LayerShell.Window.margins.bottom: 48
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.exclusionZone: -1

    onVisibleChanged: if (visible) levels = new Array(barCount).fill(0)

    Connections {
        target: backend
        // Newest level enters on the right, so speech scrolls across like a wave.
        function onLevelChanged() {
            if (backend.recording)
                overlay.levels = overlay.levels.slice(1).concat([backend.level])
        }
    }

    // Square with an accent border, like the Dikta pane in the Omarchy bar.
    Rectangle {
        anchors.fill: parent
        color: theme.background
        border.width: 2
        border.color: theme.accent
    }

    Row {
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: overlay.barCount

            Rectangle {
                required property int index
                readonly property real value: overlay.levels[index]

                anchors.verticalCenter: parent.verticalCenter  // mirrored around the centre line
                width: 4
                height: 2 + value * (overlay.height - 14)
                color: theme.accent
                opacity: 0.4 + 0.6 * value

                Behavior on height { NumberAnimation { duration: 60 } }
            }
        }
    }
}
