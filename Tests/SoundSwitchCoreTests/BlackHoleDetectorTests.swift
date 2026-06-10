import Foundation
import SoundSwitchCore
import XCTest

final class BlackHoleDetectorTests: XCTestCase {
    func testDetectsBlackHoleDevice() {
        let devices = [
            AudioDevice(name: "MacBook Speakers", uid: "built-in", isInput: false, isOutput: true, deviceType: .builtIn),
            AudioDevice(name: "BlackHole 2ch", uid: "blackhole-2ch", isInput: true, isOutput: true, deviceType: .virtual)
        ]

        XCTAssertTrue(BlackHoleDetector.isInstalled(in: devices))
        XCTAssertEqual(BlackHoleDetector.statusText(in: devices), "BlackHole 2ch detected")
    }

    func testReportsMissingBlackHole() {
        let devices = [
            AudioDevice(name: "MacBook Speakers", uid: "built-in", isInput: false, isOutput: true, deviceType: .builtIn)
        ]

        XCTAssertFalse(BlackHoleDetector.isInstalled(in: devices))
        XCTAssertEqual(BlackHoleDetector.statusText(in: devices), "BlackHole not detected")
    }
}
