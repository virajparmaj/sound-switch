import CoreAudio
import Foundation
import SoundSwitchCore
import XCTest

final class DeviceClassifierTests: XCTestCase {
    func testClassifiesBlackHoleAsVirtual() {
        let type = AudioDeviceClassifier.classify(
            name: "BlackHole 2ch",
            uid: "BlackHole2ch_UID",
            transportType: nil
        )

        XCTAssertEqual(type, .virtual)
    }

    func testClassifiesAirPlayTransport() {
        let type = AudioDeviceClassifier.classify(
            name: "Living Room",
            uid: "airplay",
            transportType: kAudioDeviceTransportTypeAirPlay
        )

        XCTAssertEqual(type, .airplay)
    }

    func testClassifiesBluetoothTransport() {
        let type = AudioDeviceClassifier.classify(
            name: "AirPods Pro",
            uid: "airpods",
            transportType: kAudioDeviceTransportTypeBluetooth
        )

        XCTAssertEqual(type, .bluetooth)
    }

    func testClassifiesMultiOutputByName() {
        let type = AudioDeviceClassifier.classify(
            name: "Multi-Output Device",
            uid: "multi",
            transportType: nil
        )

        XCTAssertEqual(type, .aggregate)
    }
}
