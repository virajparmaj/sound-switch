import Foundation

public struct AudioProfile: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var outputDeviceName: String
    public var outputDeviceUID: String?
    public var inputDeviceName: String?
    public var inputDeviceUID: String?
    public var fallbackOutputDeviceName: String?
    public var fallbackOutputDeviceUID: String?
    public var notes: String?

    public init(
        id: UUID = UUID(),
        name: String,
        outputDeviceName: String,
        outputDeviceUID: String? = nil,
        inputDeviceName: String? = nil,
        inputDeviceUID: String? = nil,
        fallbackOutputDeviceName: String? = nil,
        fallbackOutputDeviceUID: String? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.name = name
        self.outputDeviceName = outputDeviceName
        self.outputDeviceUID = outputDeviceUID
        self.inputDeviceName = inputDeviceName
        self.inputDeviceUID = inputDeviceUID
        self.fallbackOutputDeviceName = fallbackOutputDeviceName
        self.fallbackOutputDeviceUID = fallbackOutputDeviceUID
        self.notes = notes
    }
}
