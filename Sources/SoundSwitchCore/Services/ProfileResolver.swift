import Foundation

public struct ProfileResolution: Equatable, Sendable {
    public let output: AudioDevice?
    public let input: AudioDevice?
    public let fallbackApplied: Bool
    public let warning: String?

    public init(output: AudioDevice?, input: AudioDevice?, fallbackApplied: Bool, warning: String?) {
        self.output = output
        self.input = input
        self.fallbackApplied = fallbackApplied
        self.warning = warning
    }
}

public enum ProfileResolver {
    public static func resolve(profile: AudioProfile, devices: [AudioDevice]) -> ProfileResolution {
        let available = devices.filter(\.isAvailable)
        let output = findDevice(
            uid: profile.outputDeviceUID,
            name: profile.outputDeviceName,
            devices: available.filter(\.isOutput)
        )

        let input: AudioDevice?
        if profile.inputDeviceUID != nil || profile.inputDeviceName != nil {
            input = findDevice(
                uid: profile.inputDeviceUID,
                name: profile.inputDeviceName,
                devices: available.filter(\.isInput)
            )
        } else {
            input = nil
        }

        if let output {
            return ProfileResolution(output: output, input: input, fallbackApplied: false, warning: nil)
        }

        let fallback = findDevice(
            uid: profile.fallbackOutputDeviceUID,
            name: profile.fallbackOutputDeviceName,
            devices: available.filter(\.isOutput)
        )

        if let fallback {
            return ProfileResolution(output: fallback, input: input, fallbackApplied: true, warning: "Fallback applied")
        }

        return ProfileResolution(
            output: nil,
            input: input,
            fallbackApplied: false,
            warning: "Device unavailable"
        )
    }

    private static func findDevice(uid: String?, name: String?, devices: [AudioDevice]) -> AudioDevice? {
        if let uid, !uid.isEmpty, let match = devices.first(where: { $0.uid == uid }) {
            return match
        }

        guard let name, !name.isEmpty else {
            return nil
        }

        return devices.first { $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
    }
}
