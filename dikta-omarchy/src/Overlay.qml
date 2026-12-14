import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

// Recording indicator at the bottom centre that never takes keyboard focus,
// so Dikta still pastes into the window that was focused when recording started.
Window {
    id: overlay
    readonly property real dpr: {
        const ratio = overlay.devicePixelRatio
        return typeof ratio === "number" && ratio > 0 ? ratio : Screen.devicePixelRatio
    }
    // Whole physical pixels, so lines stay even at fractional scales such as 1.25.
    function px(logical) { return Math.max(1, Math.round(logical * dpr)) / dpr }
    function snap(v) { return Math.round(v * dpr) / dpr }

    readonly property real borderWidth: px(2)
    readonly property real barWidth: px(1)
    readonly property real step: px(5)  // bar plus gap; whole physical px so every gap is equal
    readonly property real inset: px(8) // space between border and bars
    readonly property int barCount: Math.floor((width - 2 * inset - barWidth) / step) + 1
    readonly property real barRate: 30
    readonly property int levelTimeout: 150
    property var levels: new Array(barCount).fill(0)
    property real phase: 0
    property real intervalPeak: 0
    property real pendingPeak: 0
    property real heldLevel: 0
    property real heldAge: 0
    property real smoothed: 0           // level with fast rise and slower fall
    property real peak: 0               // temporary: calibration evidence, logged at stop

    // A multiple of 8 keeps the centred window on whole physical pixels at 1.25 and 2.
    width: 224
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

    onVisibleChanged: {
        if (visible) {
            smoothed = 0
            peak = 0
            phase = 0
            intervalPeak = 0
            pendingPeak = 0
            heldLevel = 0
            heldAge = 0
            levels = new Array(barCount).fill(0)
        } else {
            console.log("dikta overlay: dpr", dpr, "peak level", peak.toFixed(3))
        }
    }

    onBarCountChanged: levels = new Array(barCount).fill(0)

    Connections {
        target: backend
        function onLevelChanged() {
            if (!overlay.visible)
                return

            const level = backend.level
            overlay.pendingPeak = Math.max(overlay.pendingPeak, level)
            overlay.heldLevel = level
            overlay.peak = Math.max(overlay.peak, level)
            overlay.heldAge = -1
        }
    }

    // Runs once per displayed frame, so motion stays smooth however unevenly levels arrive.
    FrameAnimation {
        running: overlay.visible
        onTriggered: {
            const dt = Math.min(frameTime, 0.1)
            // Start aging on the first frame that sees the reading so time before it does not count.
            overlay.heldAge = overlay.heldAge < 0 ? 0 : overlay.heldAge + frameTime * 1000
            // Expire the held level without dropping a peak the frame has yet to consume.
            const held = overlay.heldAge > overlay.levelTimeout ? 0 : overlay.heldLevel
            const target = Math.max(overlay.pendingPeak, held)
            overlay.pendingPeak = 0
            const tau = target > overlay.smoothed ? 0.03 : 0.15
            overlay.smoothed += (target - overlay.smoothed) * (1 - Math.exp(-dt / tau))
            let intervalPeak = Math.max(overlay.intervalPeak, overlay.smoothed)
            let phase = overlay.phase + dt * overlay.barRate
            if (phase >= 1) {
                let levels = overlay.levels
                while (phase >= 1) {
                    phase -= 1
                    levels = levels.slice(1).concat([intervalPeak])
                    intervalPeak = overlay.smoothed
                }
                overlay.levels = levels
            }
            overlay.phase = phase
            overlay.intervalPeak = intervalPeak
        }
    }

    // Square with an accent border, like the Dikta pane in the Omarchy bar.
    Rectangle {
        anchors.fill: parent
        color: theme.background
        border.width: overlay.borderWidth
        border.color: theme.accent
        border.pixelAligned: true
    }

    Item {
        anchors.fill: parent
        anchors.margins: overlay.borderWidth
        clip: true

        // All bars move as one unsnapped group, so spacing never changes and motion is even;
        // antialiased bars render the sub-pixel offset as soft edges instead of 1-or-2 px jumps.
        Item {
            x: -overlay.phase * overlay.step
            width: parent.width
            height: parent.height

            Repeater {
                model: overlay.barCount + 1

                Rectangle {
                    required property int index
                    readonly property real barLeft: overlay.snap((overlay.width - (overlay.barCount - 1) * overlay.step - overlay.barWidth) / 2)
                    readonly property real barX: barLeft + (index - overlay.phase) * overlay.step
                    readonly property real value: index < overlay.barCount ? overlay.levels[index] : overlay.intervalPeak
                    readonly property real halfHeight: overlay.px(Math.max(overlay.px(2), value * (overlay.height - 2 * overlay.inset)) / 2)

                    x: barLeft + index * overlay.step - overlay.borderWidth
                    antialiasing: true
                    width: overlay.barWidth
                    height: 2 * halfHeight
                    y: overlay.snap(overlay.height / 2) - halfHeight - overlay.borderWidth
                    color: theme.accent
                    opacity: {
                        const left = (barX + width / 2 - overlay.inset) / (4 * overlay.step)
                        const right = (barLeft + overlay.barCount * overlay.step - barX) / overlay.step
                        const t = Math.max(0, Math.min(1, left, right))
                        return t * t * (3 - 2 * t)
                    }
                }
            }
        }
    }
}
