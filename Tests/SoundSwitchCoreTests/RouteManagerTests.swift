import SoundSwitchCore
import SoundSwitchTestSupport
import XCTest

/// Fake tap that records starts/stops and can be made to fail, so `RouteManager`
/// orchestration is testable without live Core Audio. The realtime IO path in
/// `ProcessTapRouter` stays manually verified.
private final class FakeProcessTapRouter: ProcessTapRouting, @unchecked Sendable {
    var startError: ProcessTapError?
    private(set) var startedPlans: [ProcessRoutePlan] = []
    private(set) var stopCount = 0
    private var running = false

    func start(_ plan: ProcessRoutePlan) throws {
        if let startError {
            throw startError
        }
        startedPlans.append(plan)
        running = true
    }

    func stop() {
        stopCount += 1
        running = false
    }

    var isRunning: Bool { running }
}

@MainActor
final class RouteManagerTests: XCTestCase {
    func testAddRouteStartsTapAndRecordsActiveRoute() {
        let (manager, routers) = makeManager()

        let result = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        XCTAssertEqual(try result.get().status, .active)
        XCTAssertEqual(manager.routes.count, 1)
        XCTAssertEqual(manager.routes.first?.name, "Chrome")
        XCTAssertEqual(manager.routes.first?.outputID, "mon")
        XCTAssertEqual(manager.routes.first?.outputName, "Studio Monitor")
        XCTAssertEqual(routers().count, 1)
        XCTAssertEqual(routers().first?.startedPlans.count, 1)
        XCTAssertTrue(routers().first?.isRunning == true)
    }

    func testAddRouteRejectsDuplicateProcess() {
        let (manager, _) = makeManager()
        _ = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        let second = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "hp",
            processes: Self.processes, devices: Self.devices)

        XCTAssertEqual(second, .failure(.duplicate))
        XCTAssertEqual(manager.routes.count, 1)
    }

    func testAddRouteRejectsUnavailableOutput() {
        let (manager, routers) = makeManager()

        let result = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "offline",
            processes: Self.processes, devices: Self.devices)

        XCTAssertEqual(result, .failure(.planning(.outputUnavailable)))
        XCTAssertTrue(manager.routes.isEmpty)
        XCTAssertTrue(routers().isEmpty)
    }

    func testAddRouteRejectsMissingTarget() {
        let (manager, _) = makeManager()

        let result = manager.addRoute(
            processID: 999, displayName: "Ghost", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        XCTAssertEqual(result, .failure(.planning(.targetUnavailable)))
        XCTAssertTrue(manager.routes.isEmpty)
    }

    func testAddRouteRecordsFailedStatusWhenTapStartThrows() {
        let (manager, _) = makeManager(startError: .tapCreationFailed(-1))

        let result = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        XCTAssertEqual(manager.routes.count, 1)
        if case .failed(let message) = manager.routes.first?.status {
            XCTAssertEqual(message, ProcessTapError.tapCreationFailed(-1).message)
        } else {
            XCTFail("Expected failed route status")
        }
        // A failed route holds no live router, so retrying the same app is allowed.
        XCTAssertNoThrow(try result.get())
    }

    func testRemoveRouteStopsTapAndClears() {
        let (manager, routers) = makeManager()
        _ = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        manager.removeRoute(processID: 100)

        XCTAssertTrue(manager.routes.isEmpty)
        XCTAssertEqual(routers().first?.stopCount, 1)
    }

    func testReconcileDropsExitedProcess() {
        let (manager, _) = makeManager()
        _ = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        manager.reconcile(liveProcessIDs: [200], devices: Self.devices)

        XCTAssertTrue(manager.routes.isEmpty)
    }

    func testReconcileDropsDisconnectedOutput() {
        let (manager, _) = makeManager()
        _ = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        manager.reconcile(liveProcessIDs: [100], devices: [Self.speaker])

        XCTAssertTrue(manager.routes.isEmpty)
    }

    func testReconcileKeepsLiveRouteWithAvailableOutput() {
        let (manager, _) = makeManager()
        _ = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)

        manager.reconcile(liveProcessIDs: [100], devices: Self.devices)

        XCTAssertEqual(manager.routes.count, 1)
    }

    func testMultipleSimultaneousRoutes() {
        let (manager, routers) = makeManager()

        _ = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)
        _ = manager.addRoute(
            processID: 200, displayName: "Music", outputID: "hp",
            processes: Self.processes, devices: Self.devices)

        XCTAssertEqual(manager.routes.count, 2)
        XCTAssertEqual(routers().count, 2)
    }

    func testStopAllClearsEverything() {
        let (manager, routers) = makeManager()
        _ = manager.addRoute(
            processID: 100, displayName: "Chrome", outputID: "mon",
            processes: Self.processes, devices: Self.devices)
        _ = manager.addRoute(
            processID: 200, displayName: "Music", outputID: "hp",
            processes: Self.processes, devices: Self.devices)

        manager.stopAll()

        XCTAssertTrue(manager.routes.isEmpty)
        XCTAssertTrue(routers().allSatisfy { $0.stopCount == 1 })
    }

    // MARK: - Fixtures

    private func makeManager(
        startError: ProcessTapError? = nil
    ) -> (RouteManager, () -> [FakeProcessTapRouter]) {
        var created: [FakeProcessTapRouter] = []
        let manager = RouteManager(makeRouter: {
            let router = FakeProcessTapRouter()
            router.startError = startError
            created.append(router)
            return router
        })
        return (manager, { created })
    }

    private static let speaker = DeviceFixture.make(
        name: "MacBook Speakers", uid: "spk", isOutput: true, isDefaultOutput: true,
        type: .builtIn, audioObjectID: 1)
    private static let monitor = DeviceFixture.make(
        name: "Studio Monitor", uid: "mon", isOutput: true, type: .builtIn, audioObjectID: 2)
    private static let headphones = DeviceFixture.make(
        name: "Headphones", uid: "hp", isOutput: true, type: .headphones, audioObjectID: 3)
    private static let offline = DeviceFixture.make(
        name: "Offline TV", uid: "offline", isOutput: true, isAvailable: false, type: .airplay)
    private static let devices = [speaker, monitor, headphones, offline]

    private static let processes = [
        ProcessFixture.make(processID: 100, bundleIdentifier: "com.google.Chrome"),
        ProcessFixture.make(processID: 200, bundleIdentifier: "com.apple.Music"),
    ]
}
