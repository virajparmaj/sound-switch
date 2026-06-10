import Foundation
import SoundSwitchCore
import XCTest

final class ProfileStoreTests: XCTestCase {
    func testProfilesPersistAsJSON() throws {
        let tempDirectory = try makeTempDirectory()
        defer {
            try? FileManager.default.removeItem(at: tempDirectory)
        }

        let store = ProfileStore(profilesURL: tempDirectory.appendingPathComponent("profiles.json"))
        let profile = AudioProfile(
            name: "Movie Mode",
            outputDeviceName: "Ishita's TV",
            outputDeviceUID: "airplay-tv",
            inputDeviceName: "MacBook Microphone",
            inputDeviceUID: "macbook-mic",
            fallbackOutputDeviceName: "External Headphones",
            fallbackOutputDeviceUID: "headphones",
            notes: "Use when a movie is playing on TV."
        )

        try store.saveProfiles([profile])

        let loaded = try store.loadProfiles()

        XCTAssertEqual(loaded, [profile])
    }

    func testDeleteProfileRemovesOnlyMatchingProfile() throws {
        let tempDirectory = try makeTempDirectory()
        defer {
            try? FileManager.default.removeItem(at: tempDirectory)
        }

        let store = ProfileStore(profilesURL: tempDirectory.appendingPathComponent("profiles.json"))
        let first = AudioProfile(name: "Work Mode", outputDeviceName: "Headphones")
        let second = AudioProfile(name: "Quiet Mode", outputDeviceName: "MacBook Speakers")

        try store.saveProfiles([first, second])
        let remaining = try store.delete(id: first.id)

        XCTAssertEqual(remaining, [second])
    }

    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SoundSwitchTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
        return url
    }
}
