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
        let outputs = available.filter(\.isOutput)
        let inputs = available.filter(\.isInput)

        let inputExpected = profile.inputDeviceUID != nil || profile.inputDeviceName != nil
        let input =
            inputExpected
            ? findDevice(uid: profile.inputDeviceUID, name: profile.inputDeviceName, devices: inputs)
            : nil
        let inputWarning = (inputExpected && input == nil) ? "Input device unavailable" : nil

        if let output = findDevice(uid: profile.outputDeviceUID, name: profile.outputDeviceName, devices: outputs) {
            return ProfileResolution(
                output: output,
                input: input,
                fallbackApplied: false,
                warning: inputWarning
            )
        }

        if let fallback = findDevice(
            uid: profile.fallbackOutputDeviceUID, name: profile.fallbackOutputDeviceName, devices: outputs)
        {
            return ProfileResolution(
                output: fallback,
                input: input,
                fallbackApplied: true,
                warning: compose("Fallback applied", inputWarning)
            )
        }

        return ProfileResolution(
            output: nil,
            input: input,
            fallbackApplied: false,
            warning: compose("Device unavailable", inputWarning)
        )
    }

    private static func compose(_ primary: String, _ secondary: String?) -> String {
        guard let secondary else {
            return primary
        }
        return "\(primary) · \(secondary)"
    }

    private static func findDevice(uid: String?, name: String?, devices: [AudioDevice]) -> AudioDevice? {
        if let uid, !uid.isEmpty, let match = devices.first(where: { $0.uid == uid }) {
            return match
        }

        guard let name, !name.isEmpty else {
            return nil
        }

        return devices.first {
            $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
    }
}
