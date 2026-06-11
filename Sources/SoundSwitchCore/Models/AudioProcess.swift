import Foundation

public struct AudioProcess: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let audioObjectID: UInt32
    public let processID: Int32
    public let bundleIdentifier: String?
    public let isRunningOutput: Bool

    public init(
        audioObjectID: UInt32,
        processID: Int32,
        bundleIdentifier: String?,
        isRunningOutput: Bool
    ) {
        self.audioObjectID = audioObjectID
        self.processID = processID
        self.bundleIdentifier = bundleIdentifier
        self.isRunningOutput = isRunningOutput
        self.id = "\(processID)-\(audioObjectID)"
    }
}
