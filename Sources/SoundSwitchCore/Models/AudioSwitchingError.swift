import Foundation

public enum AudioSwitchingError: Error, Equatable, Sendable {
    case deviceUnavailable(String)
    case missingAudioObjectID(String)
    case unsupportedDirection(String)
    case volumeUnsupported(String)
    case coreAudioError(operation: String, status: Int32)
    case storageFailed(String)

    public var message: String {
        switch self {
        case .deviceUnavailable(let name):
            "\(name) is unavailable"
        case .missingAudioObjectID(let name):
            "\(name) is not currently connected"
        case .unsupportedDirection(let name):
            "\(name) does not support that route"
        case .volumeUnsupported(let name):
            "\(name) has no adjustable volume"
        case .coreAudioError(let operation, let status):
            "\(operation) failed (\(status))"
        case .storageFailed(let reason):
            "Storage failed: \(reason)"
        }
    }
}

extension AudioSwitchingError: LocalizedError {
    public var errorDescription: String? {
        message
    }
}
