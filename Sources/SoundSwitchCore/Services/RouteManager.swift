import Foundation

/// Owns one `ProcessTapRouting` per routed app, keyed by process id, so several
/// apps can play to different outputs simultaneously while every un-routed app
/// follows the system default. Validation reuses `ProcessRoutePlanner`; the
/// realtime tap path lives in `ProcessTapRouter` and is verified manually.
@MainActor
public final class RouteManager: RouteManaging {
    public private(set) var routes: [AppRoute] = []

    private var routers: [Int32: any ProcessTapRouting] = [:]
    private let makeRouter: @MainActor () -> any ProcessTapRouting

    public init(makeRouter: @escaping @MainActor () -> any ProcessTapRouting = { ProcessTapRouter() }) {
        self.makeRouter = makeRouter
    }

    @discardableResult
    public func addRoute(
        processID: Int32,
        displayName: String,
        outputID: String,
        processes: [AudioProcess],
        devices: [AudioDevice]
    ) -> Result<AppRoute, AddRouteError> {
        guard routers[processID] == nil else {
            return .failure(.duplicate)
        }

        let plan: ProcessRoutePlan
        switch ProcessRoutePlanner.plan(
            targetProcessID: processID,
            outputDeviceID: outputID,
            processes: processes,
            devices: devices
        ) {
        case .failure(let error):
            return .failure(.planning(error))
        case .success(let resolved):
            plan = resolved
        }

        let router = makeRouter()
        do {
            try router.start(plan)
            routers[processID] = router
            return .success(
                append(processID: processID, displayName: displayName, plan: plan, outputID: outputID, status: .active))
        } catch {
            router.stop()
            let message = (error as? ProcessTapError)?.message ?? error.localizedDescription
            return .success(
                append(
                    processID: processID, displayName: displayName, plan: plan, outputID: outputID,
                    status: .failed(message)))
        }
    }

    public func removeRoute(processID: Int32) {
        routers[processID]?.stop()
        routers[processID] = nil
        routes.removeAll { $0.processID == processID }
    }

    public func reconcile(liveProcessIDs: Set<Int32>, devices: [AudioDevice]) {
        let availableOutputIDs = Set(devices.filter { $0.isOutput && $0.isAvailable }.map(\.id))
        let stale = routes.filter { route in
            !liveProcessIDs.contains(route.processID) || !availableOutputIDs.contains(route.outputID)
        }
        for route in stale {
            removeRoute(processID: route.processID)
        }
    }

    public func stopAll() {
        for router in routers.values {
            router.stop()
        }
        routers.removeAll()
        routes.removeAll()
    }

    private func append(
        processID: Int32,
        displayName: String,
        plan: ProcessRoutePlan,
        outputID: String,
        status: RouteStatus
    ) -> AppRoute {
        let route = AppRoute(
            processID: processID,
            name: displayName,
            outputID: outputID,
            outputName: plan.outputDeviceName,
            status: status
        )
        routes.append(route)
        return route
    }
}
