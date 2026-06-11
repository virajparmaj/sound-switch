import Foundation

/// Abstracts a single process-tap route (one tap + aggregate device + IOProc) so
/// `RouteManager` can be unit-tested with a fake instead of live Core Audio. The
/// production implementation is `ProcessTapRouter`; the realtime IO path stays
/// manually verified.
public protocol ProcessTapRouting: AnyObject, Sendable {
    func start(_ plan: ProcessRoutePlan) throws
    func stop()
    var isRunning: Bool { get }
}
