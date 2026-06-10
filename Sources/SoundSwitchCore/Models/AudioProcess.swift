import Foundation

public struct AudioProcess: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let audioObjectID: UInt32
    public let processID: Int32
    public let bundleIdentifier: String?
    public let isRunningInput: Bool
    public let isRunningOutput: Bool
    public let outputDeviceObjectIDs: [UInt32]

    public init(
        audioObjectID: UInt32,
        processID: Int32,
        bundleIdentifier: String?,
        isRunningInput: Bool,
        isRunningOutput: Bool,
        outputDeviceObjectIDs: [UInt32]
    ) {
        self.audioObjectID = audioObjectID
        self.processID = processID
        self.bundleIdentifier = bundleIdentifier
        self.isRunningInput = isRunningInput
        self.isRunningOutput = isRunningOutput
        self.outputDeviceObjectIDs = outputDeviceObjectIDs
        self.id = "\(processID)-\(audioObjectID)"
    }
}
