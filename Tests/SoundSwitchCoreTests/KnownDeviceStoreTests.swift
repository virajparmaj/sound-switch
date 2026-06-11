import Foundation
import SoundSwitchCore
import SoundSwitchTestSupport
import XCTest

final class KnownDeviceStoreTests: XCTestCase {
    func testRecordWritesOnlyWhenDeviceSetChanges() throws {
        let directory = try makeTempDirectory()
        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let store = KnownDeviceStore(devicesURL: directory.appendingPathComponent("known-devices.json"))
        let speakers = DeviceFixture.make(name: "MacBook Speakers", uid: "spk", isOutput: true, type: .builtIn)
        let headphones = DeviceFixture.make(name: "External Headphones", uid: "hp", isOutput: true, type: .headphones)

        XCTAssertTrue(store.record([speakers]), "First record should write")
        XCTAssertFalse(store.record([speakers]), "Unchanged set should not write")
        XCTAssertTrue(store.record([speakers, headphones]), "New device should write")
        XCTAssertFalse(store.record([speakers, headphones]), "Unchanged larger set should not write")
    }

    func testRecordIgnoresVolatileStateChanges() throws {
        let directory = try makeTempDirectory()
        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let store = KnownDeviceStore(devicesURL: directory.appendingPathComponent("known-devices.json"))
        let connected = DeviceFixture.make(
            name: "MacBook Speakers", uid: "spk", isOutput: true,
            isDefaultOutput: true, type: .builtIn, outputVolume: 0.4
        )
        let sameIdentityDifferentVolume = DeviceFixture.make(
            name: "MacBook Speakers", uid: "spk", isOutput: true,
            isDefaultOutput: false, type: .builtIn, outputVolume: 0.9
        )

        XCTAssertTrue(store.record([connected]), "First record should write")
        XCTAssertFalse(
            store.record([sameIdentityDifferentVolume]),
            "Volume/default changes on the same device should not trigger a write"
        )
    }

    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SoundSwitchKnownDeviceTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
        return url
    }
}
