import Foundation

public struct AudioDevice: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let uid: String
    public let audioObjectID: UInt32?
    public let isInput: Bool
    public let isOutput: Bool
    public let isDefaultInput: Bool
    public let isDefaultOutput: Bool
    public let deviceType: DeviceType
    public let isAvailable: Bool
    public let outputVolume: Float?

    public init(
        id: String? = nil,
        name: String,
        uid: String,
        audioObjectID: UInt32? = nil,
        isInput: Bool,
        isOutput: Bool,
        isDefaultInput: Bool = false,
        isDefaultOutput: Bool = false,
        deviceType: DeviceType,
        isAvailable: Bool = true,
        outputVolume: Float? = nil
    ) {
        let stableID = uid.isEmpty ? "\(audioObjectID ?? 0)-\(name)" : uid
        self.id = id ?? stableID
        self.name = name
        self.uid = uid
        self.audioObjectID = audioObjectID
        self.isInput = isInput
        self.isOutput = isOutput
        self.isDefaultInput = isDefaultInput
        self.isDefaultOutput = isDefaultOutput
        self.deviceType = deviceType
        self.isAvailable = isAvailable
        self.outputVolume = outputVolume
    }

    public func asUnavailable() -> AudioDevice {
        AudioDevice(
            id: id,
            name: name,
            uid: uid,
            audioObjectID: nil,
            isInput: isInput,
            isOutput: isOutput,
            isDefaultInput: false,
            isDefaultOutput: false,
            deviceType: deviceType,
            isAvailable: false,
            outputVolume: nil
        )
    }
}
