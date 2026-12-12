import AppKit
import XCTest
@testable import Dikta

@MainActor
final class RecordingWaveformTests: XCTestCase {
    func testSpeechScrollsInFromRightAndAgedLevelsDropOut() {
        let view = RecordingWaveformView(frame: .zero)
        let newest = RecordingWaveformView.barCount - 1

        view.append(rms: 0.02)
        let speech = view.level(at: newest)
        XCTAssertGreaterThan(speech, 0)
        XCTAssertLessThan(speech, 1)
        view.append(rms: 0)
        XCTAssertEqual(view.level(at: newest), 0)
        XCTAssertEqual(view.level(at: newest - 1), speech)

        for _ in 0..<(newest - 1) { view.append(rms: 0) }
        XCTAssertEqual(view.level(at: 0), speech)
        view.append(rms: 0)
        XCTAssertTrue((0...newest).allSatisfy { view.level(at: $0) == 0 })
    }

    func testHeadsetPresetMakesQuietAudioVisibleAndNewRecordingClearsHistory() {
        let view = RecordingWaveformView(frame: .zero)
        let newest = RecordingWaveformView.barCount - 1
        view.append(rms: 0.001)
        XCTAssertEqual(view.level(at: newest), 0)
        view.append(rms: 0.8)
        XCTAssertEqual(view.level(at: newest), 1)

        view.reset(micSensitivity: .headset)
        view.append(rms: 0.001)
        XCTAssertGreaterThan(view.level(at: newest), 0)
        XCTAssertEqual(view.level(at: newest - 1), 0)
    }

    func testPanelIsClickThroughAndLeavesKeyWindowUnchanged() throws {
        guard NSScreen.main != nil else { throw XCTSkip("No interactive display") }
        let keyWindow = NSApp.keyWindow
        let panel = RecordingWaveformPanel { 0.02 }
        defer { panel.hide() }

        panel.show(micSensitivity: .normal)
        XCTAssertTrue(panel.isVisible)
        XCTAssertTrue(panel.ignoresMouseEvents)
        XCTAssertFalse(panel.canBecomeKey)
        XCTAssertTrue(NSApp.keyWindow === keyWindow)
        let visibleFrame = try XCTUnwrap(panel.screen?.visibleFrame)
        XCTAssertEqual(panel.frame.midX, visibleFrame.midX, accuracy: 1)
        XCTAssertEqual(panel.frame.minY, visibleFrame.minY + 24, accuracy: 1)

        panel.hide()
        XCTAssertFalse(panel.isVisible)
    }
}
