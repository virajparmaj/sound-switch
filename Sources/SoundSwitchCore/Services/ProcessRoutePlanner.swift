import Foundation

/// Errors surfaced by the experimental process-tap router.
public enum ProcessTapError: Error, Equatable, Sendable {
    case targetUnavailable
    case outputUnavailable
    case tapCreationFailed(Int32)
    case aggregateCreationFailed(Int32)
    case ioProcFailed(Int32)

    public var message: String {
        switch self {
        case .targetUnavailable:
            "Target app is no longer producing audio"
        case .outputUnavailable:
            "Selected output device is unavailable"
        case .tapCreationFailed(let status):
            "Could not tap the app's audio (\(status))"
        case .aggregateCreationFailed(let status):
            "Could not build the routing device (\(status))"
        case .ioProcFailed(let status):
            "Could not start audio routing (\(status))"
        }
    }
}

extension ProcessTapError: LocalizedError {
    public var errorDescription: String? {
        message
    }
}

/// A validated request to route one process's audio to a specific output.
public struct ProcessRoutePlan: Equatable, Sendable {
    public let targetProcessObjectID: UInt32
    public let targetProcessID: Int32
    public let targetName: String
    public let outputDeviceObjectID: UInt32
    public let outputDeviceUID: String
    public let outputDeviceName: String

    public init(
        targetProcessObjectID: UInt32,
        targetProcessID: Int32,
        targetName: String,
        outputDeviceObjectID: UInt32,
        outputDeviceUID: String,
        outputDeviceName: String
    ) {
        self.targetProcessObjectID = targetProcessObjectID
        self.targetProcessID = targetProcessID
        self.targetName = targetName
        self.outputDeviceObjectID = outputDeviceObjectID
        self.outputDeviceUID = outputDeviceUID
        self.outputDeviceName = outputDeviceName
    }
}

/// Pure validation that turns a target-process + output-device selection into a
/// `ProcessRoutePlan`, or an error. Kept separate from the CoreAudio mechanism
/// so the gating logic is unit-testable without live audio hardware.
public enum ProcessRoutePlanner {
    public static func plan(
        targetProcessID: Int32,
        outputDeviceID: String,
        processes: [AudioProcess],
        devices: [AudioDevice]
    ) -> Result<ProcessRoutePlan, ProcessTapError> {
        guard let process = processes.first(where: { $0.processID == targetProcessID }) else {
            return .failure(.targetUnavailable)
        }

        guard
            let output = devices.first(where: { $0.id == outputDeviceID && $0.isOutput && $0.isAvailable }),
            let outputObjectID = output.audioObjectID
        else {
            return .failure(.outputUnavailable)
        }

        return .success(
            ProcessRoutePlan(
                targetProcessObjectID: process.audioObjectID,
                targetProcessID: process.processID,
                targetName: process.bundleIdentifier ?? "PID \(process.processID)",
                outputDeviceObjectID: outputObjectID,
                outputDeviceUID: output.uid,
                outputDeviceName: output.name
            )
        )
    }
}
