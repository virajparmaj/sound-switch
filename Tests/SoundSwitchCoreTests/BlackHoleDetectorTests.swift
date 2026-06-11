import Foundation
import SoundSwitchCore
import XCTest

final class BlackHoleDetectorTests: XCTestCase {
    func testDetectsBlackHoleDevice() {
        let devices = [
            AudioDevice(
                name: "MacBook Speakers", uid: "built-in", isInput: false, isOutput: true, deviceType: .builtIn),
            AudioDevice(
                name: "BlackHole 2ch", uid: "blackhole-2ch", isInput: true, isOutput: true, deviceType: .virtual),
        ]

        XCTAssertTrue(BlackHoleDetector.isInstalled(in: devices))
        XCTAssertEqual(BlackHoleDetector.statusText(in: devices), "BlackHole detected")
    }

    func testDetectsAnyBlackHoleChannelVariant() {
        for name in ["BlackHole 2ch", "BlackHole 16ch", "BlackHole 64ch"] {
            let device = AudioDevice(
                name: name,
                uid: name.lowercased().replacingOccurrences(of: " ", with: "-"),
                isInput: true,
                isOutput: true,
                deviceType: .virtual
            )
            XCTAssertTrue(BlackHoleDetector.isBlackHole(device), "\(name) should be detected as BlackHole")
        }
    }

    func testReportsMissingBlackHole() {
        let devices = [
            AudioDevice(name: "MacBook Speakers", uid: "built-in", isInput: false, isOutput: true, deviceType: .builtIn)
        ]

        XCTAssertFalse(BlackHoleDetector.isInstalled(in: devices))
        XCTAssertEqual(BlackHoleDetector.statusText(in: devices), "BlackHole not detected")
    }
}
