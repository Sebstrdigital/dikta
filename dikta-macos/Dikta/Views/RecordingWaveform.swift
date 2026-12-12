import AppKit

@MainActor
final class RecordingWaveformPanel: NSPanel {
    private let frost = NSVisualEffectView(frame: .zero)
    private let waveform = RecordingWaveformView(frame: .zero)
    private let readRMS: () -> Float
    private var timer: Timer?

    init(readRMS: @escaping () -> Float) {
        self.readRMS = readRMS
        let bounds = NSRect(x: 0, y: 0, width: 220, height: 48)
        super.init(
            contentRect: bounds,
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
        )
        let radius = bounds.height / 2
        frost.frame = bounds
        frost.material = .menu
        frost.blendingMode = .behindWindow
        frost.state = .active
        frost.maskImage = NSImage(size: bounds.size, flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }

        waveform.frame = bounds
        waveform.autoresizingMask = [.width, .height]
        waveform.wantsLayer = true
        waveform.layer?.cornerRadius = radius
        waveform.layer?.backgroundColor = NSColor(white: 1, alpha: 0.10).cgColor

        let content = NSView(frame: bounds)
        content.addSubview(frost)
        content.addSubview(waveform)
        contentView = content
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        animationBehavior = .none
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        setAccessibilityLabel("Microphone recording")

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(updateBackdropOpacity),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil
        )
        updateBackdropOpacity()
    }

    @objc private func updateBackdropOpacity() {
        // Fade only the frosting so fine detail behind the pill and the bars both stay visible.
        frost.alphaValue = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? 1 : 0.55
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func show(micSensitivity: MicSensitivity) {
        let pointer = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main else { return }

        waveform.reset(micSensitivity: micSensitivity)
        let visible = screen.visibleFrame
        setFrameOrigin(NSPoint(x: visible.midX - frame.width / 2, y: visible.minY + 24))
        orderFrontRegardless()

        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                if let self { self.waveform.append(rms: self.readRMS()) }
            }
        }
        timer.tolerance = 0.005
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func hide() {
        timer?.invalidate()
        timer = nil
        orderOut(nil)
    }
}

@MainActor
final class RecordingWaveformView: NSView {
    static let barCount = 32
    private var levels = [CGFloat](repeating: 0, count: RecordingWaveformView.barCount)
    private var next = 0
    private var floor: Float = MicSensitivity.normal.silenceRMSThreshold / 4

    func reset(micSensitivity: MicSensitivity) {
        floor = micSensitivity.silenceRMSThreshold / 4
        for index in levels.indices { levels[index] = 0 }
        next = 0
        needsDisplay = true
    }

    func append(rms: Float) {
        // Use the selected mic preset as the reference for a 38 dB display range.
        levels[next] = rms > floor ? CGFloat(min(1, log10(rms / floor) / 1.9)) : 0
        next = (next + 1) % levels.count
        needsDisplay = true
    }

    func level(at index: Int) -> CGFloat {
        levels[(next + index) % levels.count]
    }

    override func draw(_ dirtyRect: NSRect) {
        let reducedMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let count = reducedMotion ? 1 : levels.count
        let width: CGFloat = reducedMotion ? 6 : 3
        let spacing: CGFloat = 3
        let startX = bounds.midX - (CGFloat(count) * (width + spacing) - spacing) / 2
        let bars = NSBezierPath()
        for index in 0..<count {
            let value = level(at: reducedMotion ? levels.count - 1 : index)
            let height = 2 + value * (bounds.height - 20)
            let x = startX + CGFloat(index) * (width + spacing)
            bars.appendRoundedRect(NSRect(x: x, y: bounds.midY - height / 2, width: width, height: height),
                                   xRadius: width / 2, yRadius: min(width / 2, height / 2))
        }
        NSColor.labelColor.setFill()
        bars.fill()
    }
}
