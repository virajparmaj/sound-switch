import CoreAudio
import Foundation

public final class AudioSwitchingService: @unchecked Sendable {
    private let systemObject = AudioObjectID(kAudioObjectSystemObject)

    public init() {}

    public func setDefaultOutput(_ device: AudioDevice) throws {
        guard device.isAvailable else {
            throw AudioSwitchingError.deviceUnavailable(device.name)
        }

        guard device.isOutput else {
            throw AudioSwitchingError.unsupportedDirection(device.name)
        }

        guard let audioObjectID = device.audioObjectID else {
            throw AudioSwitchingError.missingAudioObjectID(device.name)
        }

        try setDefaultDevice(
            audioObjectID,
            selector: kAudioHardwarePropertyDefaultOutputDevice,
            operation: "Set output"
        )

        try setDefaultDevice(
            audioObjectID,
            selector: kAudioHardwarePropertyDefaultSystemOutputDevice,
            operation: "Set system output"
        )
    }

    public func setDefaultInput(_ device: AudioDevice) throws {
        guard device.isAvailable else {
            throw AudioSwitchingError.deviceUnavailable(device.name)
        }

        guard device.isInput else {
            throw AudioSwitchingError.unsupportedDirection(device.name)
        }

        guard let audioObjectID = device.audioObjectID else {
            throw AudioSwitchingError.missingAudioObjectID(device.name)
        }

        try setDefaultDevice(
            audioObjectID,
            selector: kAudioHardwarePropertyDefaultInputDevice,
            operation: "Set input"
        )
    }

    private func setDefaultDevice(
        _ deviceID: AudioObjectID,
        selector: AudioObjectPropertySelector,
        operation: String
    ) throws {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var mutableDeviceID = deviceID
        let dataSize = UInt32(MemoryLayout<AudioObjectID>.size)

        let status = AudioObjectSetPropertyData(
            systemObject,
            &address,
            0,
            nil,
            dataSize,
            &mutableDeviceID
        )

        guard status == noErr else {
            throw AudioSwitchingError.coreAudioError(operation: operation, status: status)
        }
    }
}
