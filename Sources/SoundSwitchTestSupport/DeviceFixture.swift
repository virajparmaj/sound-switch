import SoundSwitchCore

/// Shared `AudioDevice` builder for the XCTest suites and the Checks runner, so
/// fixture construction lives in one place instead of being copied per target.
public enum DeviceFixture {
    public static func make(
        name: String,
        uid: String,
        isInput: Bool = false,
        isOutput: Bool = false,
        isDefaultInput: Bool = false,
        isDefaultOutput: Bool = false,
        isAvailable: Bool = true,
        type: DeviceType = .unknown,
        audioObjectID: UInt32? = nil,
        outputVolume: Float? = nil
    ) -> AudioDevice {
        AudioDevice(
            name: name,
            uid: uid,
            audioObjectID: audioObjectID,
            isInput: isInput,
            isOutput: isOutput,
            isDefaultInput: isDefaultInput,
            isDefaultOutput: isDefaultOutput,
            deviceType: type,
            isAvailable: isAvailable,
            outputVolume: outputVolume
        )
    }
}
