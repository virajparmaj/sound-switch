import Foundation
import SoundSwitchCore
import XCTest

final class KnownDeviceStoreTests: XCTestCase {
    func testRecordWritesOnlyWhenDeviceSetChanges() throws {
        let directory = try makeTempDirectory()
        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let store = KnownDeviceStore(devicesURL: directory.appendingPathComponent("known-devices.json"))
        let speakers = makeDevice(name: "MacBook Speakers", uid: "spk", type: .builtIn)
        let headphones = makeDevice(name: "External Headphones", uid: "hp", type: .headphones)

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
        let connected = makeDevice(
            name: "MacBook Speakers", uid: "spk", type: .builtIn, isDefaultOutput: true, volume: 0.4)
        let sameIdentityDifferentVolume = makeDevice(
            name: "MacBook Speakers", uid: "spk", type: .builtIn, isDefaultOutput: false, volume: 0.9)

        XCTAssertTrue(store.record([connected]), "First record should write")
        XCTAssertFalse(
            store.record([sameIdentityDifferentVolume]),
            "Volume/default changes on the same device should not trigger a write"
        )
    }

    private func makeDevice(
        name: String,
        uid: String,
        type: DeviceType,
        isDefaultOutput: Bool = false,
        volume: Float? = nil
    ) -> AudioDevice {
        AudioDevice(
            name: name,
            uid: uid,
            audioObjectID: 1,
            isInput: false,
            isOutput: true,
            isDefaultOutput: isDefaultOutput,
            deviceType: type,
            outputVolume: volume
        )
    }

    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SoundSwitchKnownDeviceTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
        return url
    }
}
