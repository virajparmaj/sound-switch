import Foundation

/// Live state of one per-app output route.
public enum RouteStatus: Equatable, Sendable {
    /// The tap is running and the app's audio is playing to the chosen output.
    case active
    /// The tap could not start; the message is shown inline on the route row
    /// (e.g. "blocked — DRM?").
    case failed(String)
}

/// One active (or failed) per-app output route: a single audible app sent to a
/// specific output device while every un-routed app follows the system default.
public struct AppRoute: Identifiable, Equatable, Sendable {
    public var id: Int32 { processID }
    public let processID: Int32
    public let name: String
    public let outputID: String
    public let outputName: String
    public var status: RouteStatus

    public init(
        processID: Int32,
        name: String,
        outputID: String,
        outputName: String,
        status: RouteStatus
    ) {
        self.processID = processID
        self.name = name
        self.outputID = outputID
        self.outputName = outputName
        self.status = status
    }
}

/// Pre-flight failures that prevent a route row from being created at all.
/// Runtime tap failures are surfaced on the row via `RouteStatus.failed` instead.
public enum AddRouteError: Error, Equatable, Sendable {
    /// The app already has an active route.
    case duplicate
    /// `ProcessRoutePlanner` rejected the target process or output device.
    case planning(ProcessTapError)

    public var message: String {
        switch self {
        case .duplicate:
            "That app is already routed"
        case .planning(let error):
            error.message
        }
    }
}

extension AddRouteError: LocalizedError {
    public var errorDescription: String? {
        message
    }
}
