import Foundation

/// Owns the set of active per-app output routes. Abstracts `RouteManager` so the
/// view model can be tested with a fake instead of driving live Core Audio taps.
@MainActor
public protocol RouteManaging: AnyObject {
    /// Current routes, active and failed, in insertion order.
    var routes: [AppRoute] { get }

    /// Validates and starts a route for `processID` sending its audio to `outputID`.
    /// Returns the resulting `AppRoute` (which may carry `.failed` if the tap could
    /// not start), or an `AddRouteError` for pre-flight rejections.
    @discardableResult
    func addRoute(
        processID: Int32,
        displayName: String,
        outputID: String,
        processes: [AudioProcess],
        devices: [AudioDevice]
    ) -> Result<AppRoute, AddRouteError>

    /// Stops and removes the route for `processID`; the app un-mutes automatically.
    func removeRoute(processID: Int32)

    /// Drops routes whose app has exited (`processID` not in `liveProcessIDs`) or
    /// whose output device is no longer an available output in `devices`.
    func reconcile(liveProcessIDs: Set<Int32>, devices: [AudioDevice])

    /// Stops and clears every route (used on quit).
    func stopAll()
}
