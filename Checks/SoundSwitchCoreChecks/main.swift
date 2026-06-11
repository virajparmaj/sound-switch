import CoreAudio
import Foundation
import SoundSwitchCore

enum CheckFailure: Error, CustomStringConvertible {
    case failed(String)

    var description: String {
        switch self {
        case .failed(let message):
            message
        }
    }
}

func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CheckFailure.failed(message)
    }
}

func makeDevice(
    name: String,
    uid: String,
    isInput: Bool = false,
    isOutput: Bool = false,
    isAvailable: Bool = true,
    type: DeviceType = .unknown
) -> AudioDevice {
    AudioDevice(
        name: name,
        uid: uid,
        isInput: isInput,
        isOutput: isOutput,
        deviceType: type,
        isAvailable: isAvailable
    )
}

func runChecks() throws {
    try check(
        AudioDeviceClassifier.classify(name: "BlackHole 2ch", uid: "blackhole-2ch", transportType: nil) == .virtual,
        "BlackHole should classify as virtual"
    )
    try check(
        AudioDeviceClassifier.classify(
            name: "Living Room", uid: "airplay", transportType: kAudioDeviceTransportTypeAirPlay) == .airplay,
        "AirPlay transport should classify as AirPlay"
    )
    try check(
        AudioDeviceClassifier.classify(
            name: "AirPods Pro", uid: "airpods", transportType: kAudioDeviceTransportTypeBluetooth) == .bluetooth,
        "Bluetooth transport should classify as Bluetooth"
    )
    try check(
        AudioDeviceClassifier.classify(name: "Multi-Output Device", uid: "multi", transportType: nil) == .aggregate,
        "Multi-Output should classify as aggregate"
    )

    let blackHoleDevices = [
        makeDevice(name: "MacBook Speakers", uid: "built-in", isOutput: true, type: .builtIn),
        makeDevice(name: "BlackHole 2ch", uid: "blackhole-2ch", isInput: true, isOutput: true, type: .virtual),
    ]
    try check(BlackHoleDetector.isInstalled(in: blackHoleDevices), "BlackHole should be detected")

    for variant in ["BlackHole 2ch", "BlackHole 16ch", "BlackHole 64ch"] {
        let device = makeDevice(name: variant, uid: variant, isOutput: true, type: .virtual)
        try check(BlackHoleDetector.isBlackHole(device), "\(variant) should be detected as BlackHole")
    }
    try check(
        !BlackHoleDetector.isBlackHole(makeDevice(name: "MacBook Speakers", uid: "built-in", isOutput: true)),
        "Non-BlackHole device should not be detected"
    )

    let namedDevice = makeDevice(name: "External Headphones", uid: "old", isOutput: true)
    let uidDevice = makeDevice(name: "Renamed Headphones", uid: "new", isOutput: true)
    let uidProfile = AudioProfile(name: "Work", outputDeviceName: "External Headphones", outputDeviceUID: "new")
    try check(
        ProfileResolver.resolve(profile: uidProfile, devices: [namedDevice, uidDevice]).output == uidDevice,
        "Profiles should resolve output by UID before name"
    )

    let fallback = makeDevice(name: "External Headphones", uid: "fallback", isOutput: true)
    let fallbackProfile = AudioProfile(
        name: "Movie",
        outputDeviceName: "Ishita's TV",
        outputDeviceUID: "missing",
        fallbackOutputDeviceName: "External Headphones",
        fallbackOutputDeviceUID: "fallback"
    )
    let resolution = ProfileResolver.resolve(profile: fallbackProfile, devices: [fallback])
    try check(resolution.output == fallback, "Missing profile output should use fallback")
    try check(resolution.fallbackApplied, "Fallback flag should be set")

    let speakers = makeDevice(name: "MacBook Speakers", uid: "spk", isOutput: true)
    let missingInputProfile = AudioProfile(
        name: "Call",
        outputDeviceName: "MacBook Speakers",
        outputDeviceUID: "spk",
        inputDeviceName: "External Mic",
        inputDeviceUID: "mic"
    )
    let missingInputResolution = ProfileResolver.resolve(profile: missingInputProfile, devices: [speakers])
    try check(missingInputResolution.output == speakers, "Output should still resolve when input is missing")
    try check(missingInputResolution.input == nil, "Missing input should resolve to nil")
    try check(
        missingInputResolution.warning == "Input device unavailable",
        "Missing profile input should surface a warning"
    )

    let tempDirectory = FileManager.default.temporaryDirectory
        .appendingPathComponent("SoundSwitchChecks-\(UUID().uuidString)", isDirectory: true)
    defer {
        try? FileManager.default.removeItem(at: tempDirectory)
    }
    try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true, attributes: nil)
    let store = ProfileStore(profilesURL: tempDirectory.appendingPathComponent("profiles.json"))
    let storedProfile = AudioProfile(name: "Quiet Mode", outputDeviceName: "MacBook Speakers")
    try store.saveProfiles([storedProfile])
    let loadedProfiles = try store.loadProfiles()
    try check(loadedProfiles == [storedProfile], "Profiles should persist as JSON")

    let plistURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        .appendingPathComponent("Resources/Info.plist")
    let data = try Data(contentsOf: plistURL)
    let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
    try check(
        plist?["CFBundleIdentifier"] as? String == SoundSwitchConstants.bundleIdentifier,
        "Bundle identifier should match")
    try check(
        plist?["CFBundleShortVersionString"] as? String == SoundSwitchConstants.version, "Bundle version should match")
    try check(plist?["LSMinimumSystemVersion"] as? String == "15.0", "Minimum system version should be macOS 15")
    try check(plist?["LSUIElement"] as? Bool == true, "App should be dockless via LSUIElement")
}

do {
    try runChecks()
    print("SoundSwitchCoreChecks passed")
} catch {
    fputs("SoundSwitchCoreChecks failed: \(error)\n", stderr)
    exit(1)
}
