import Foundation
import SoundSwitchCore
import XCTest

final class ProfileResolverTests: XCTestCase {
    func testResolvesOutputByUIDBeforeName() {
        let namedDevice = makeDevice(name: "External Headphones", uid: "old", isOutput: true)
        let uidDevice = makeDevice(name: "Renamed Headphones", uid: "new", isOutput: true)
        let profile = AudioProfile(
            name: "Work",
            outputDeviceName: "External Headphones",
            outputDeviceUID: "new"
        )

        let resolution = ProfileResolver.resolve(profile: profile, devices: [namedDevice, uidDevice])

        XCTAssertEqual(resolution.output, uidDevice)
        XCTAssertFalse(resolution.fallbackApplied)
        XCTAssertNil(resolution.warning)
    }

    func testAppliesFallbackWhenPrimaryOutputIsMissing() {
        let fallback = makeDevice(name: "External Headphones", uid: "fallback", isOutput: true)
        let profile = AudioProfile(
            name: "Movie",
            outputDeviceName: "Ishita's TV",
            outputDeviceUID: "missing",
            fallbackOutputDeviceName: "External Headphones",
            fallbackOutputDeviceUID: "fallback"
        )

        let resolution = ProfileResolver.resolve(profile: profile, devices: [fallback])

        XCTAssertEqual(resolution.output, fallback)
        XCTAssertTrue(resolution.fallbackApplied)
        XCTAssertEqual(resolution.warning, "Fallback applied")
    }

    func testWarnsWhenProfileInputIsUnavailable() {
        let output = makeDevice(name: "MacBook Speakers", uid: "spk", isOutput: true)
        let profile = AudioProfile(
            name: "Call",
            outputDeviceName: "MacBook Speakers",
            outputDeviceUID: "spk",
            inputDeviceName: "External Mic",
            inputDeviceUID: "mic"
        )

        let resolution = ProfileResolver.resolve(profile: profile, devices: [output])

        XCTAssertEqual(resolution.output, output)
        XCTAssertNil(resolution.input)
        XCTAssertEqual(resolution.warning, "Input device unavailable")
    }

    func testUnavailableDevicesAreNotSelected() {
        let missing = makeDevice(name: "Ishita's TV", uid: "tv", isOutput: true, isAvailable: false)
        let profile = AudioProfile(name: "Movie", outputDeviceName: "Ishita's TV", outputDeviceUID: "tv")

        let resolution = ProfileResolver.resolve(profile: profile, devices: [missing])

        XCTAssertNil(resolution.output)
        XCTAssertEqual(resolution.warning, "Device unavailable")
    }

    private func makeDevice(
        name: String,
        uid: String,
        isInput: Bool = false,
        isOutput: Bool = false,
        isAvailable: Bool = true
    ) -> AudioDevice {
        AudioDevice(
            name: name,
            uid: uid,
            isInput: isInput,
            isOutput: isOutput,
            deviceType: .unknown,
            isAvailable: isAvailable
        )
    }
}
