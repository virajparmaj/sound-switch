import Foundation
import SoundSwitchCore
import XCTest

@testable import SoundSwitch

@MainActor
final class AudioViewModelTests: XCTestCase {
    nonisolated(unsafe) private var tempDirectory: URL!

    override func setUpWithError() throws {
        tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SoundSwitchVMTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDirectory)
    }

    func testSwitchOutputRecordsDeviceAndStatus() {
        let (viewModel, _, switching) = makeViewModel()

        viewModel.switchOutput(Self.headphones)

        XCTAssertEqual(switching.outputs, [Self.headphones])
        XCTAssertEqual(viewModel.statusMessage, "Output switched")
        XCTAssertFalse(viewModel.statusIsWarning)
    }

    func testSwitchOutputSurfacesErrorAsWarning() {
        let switching = FakeSwitching()
        switching.error = AudioSwitchingError.deviceUnavailable("Headphones")
        let (viewModel, _, _) = makeViewModel(switching: switching)

        viewModel.switchOutput(Self.headphones)

        XCTAssertTrue(viewModel.statusIsWarning)
        XCTAssertEqual(viewModel.statusMessage, "Headphones is unavailable")
    }

    func testSwitchInputRecordsDevice() {
        let (viewModel, _, switching) = makeViewModel()

        viewModel.switchInput(Self.mic)

        XCTAssertEqual(switching.inputs, [Self.mic])
        XCTAssertEqual(viewModel.statusMessage, "Input switched")
    }

    func testSetOutputVolumeForwardsCurrentOutput() {
        let (viewModel, provider, _) = makeViewModel()

        viewModel.setOutputVolume(0.25)

        XCTAssertEqual(provider.setVolumeCalls.count, 1)
        XCTAssertEqual(provider.setVolumeCalls.first?.device, Self.speaker)
        XCTAssertEqual(provider.setVolumeCalls.first?.value, 0.25)
    }

    func testSaveCurrentProfilePersists() {
        let (viewModel, _, _) = makeViewModel()
        viewModel.profileDraftName = "Desk"

        viewModel.saveCurrentProfile()

        XCTAssertEqual(viewModel.profiles.count, 1)
        XCTAssertEqual(viewModel.profiles.first?.name, "Desk")
        XCTAssertEqual(viewModel.profiles.first?.outputDeviceName, "MacBook Speakers")
        XCTAssertEqual(viewModel.statusMessage, "Profile saved")
    }

    func testApplyProfileSwitchesOutputAndWarnsOnMissingInput() {
        let (viewModel, _, switching) = makeViewModel()
        let profile = AudioProfile(
            name: "Call",
            outputDeviceName: "MacBook Speakers",
            outputDeviceUID: "spk",
            inputDeviceName: "External Mic",
            inputDeviceUID: "missing-mic"
        )

        viewModel.applyProfile(profile)

        XCTAssertEqual(switching.outputs, [Self.speaker])
        XCTAssertTrue(switching.inputs.isEmpty)
        XCTAssertTrue(viewModel.statusIsWarning)
        XCTAssertEqual(viewModel.statusMessage, "Input device unavailable")
    }

    func testRenameProfileUpdatesName() {
        let (viewModel, _, _) = makeViewModel()
        viewModel.profileDraftName = "Old"
        viewModel.saveCurrentProfile()
        let profile = viewModel.profiles[0]

        viewModel.beginRename(profile)
        XCTAssertEqual(viewModel.editingProfileID, profile.id)

        viewModel.editingProfileName = "New"
        viewModel.commitRename(profile)

        XCTAssertEqual(viewModel.profiles.first?.name, "New")
        XCTAssertNil(viewModel.editingProfileID)
    }

    func testDeleteProfileRemovesIt() {
        let (viewModel, _, _) = makeViewModel()
        viewModel.profileDraftName = "Temp"
        viewModel.saveCurrentProfile()
        let profile = viewModel.profiles[0]

        viewModel.deleteProfile(profile)

        XCTAssertTrue(viewModel.profiles.isEmpty)
    }

    func testResetProfilesClearsAll() {
        let (viewModel, _, _) = makeViewModel()
        viewModel.profileDraftName = "A"
        viewModel.saveCurrentProfile()
        viewModel.profileDraftName = "B"
        viewModel.saveCurrentProfile()
        XCTAssertEqual(viewModel.profiles.count, 2)

        viewModel.resetProfiles()

        XCTAssertTrue(viewModel.profiles.isEmpty)
    }

    func testTransientStatusAutoDismisses() async throws {
        let (viewModel, _, _) = makeViewModel(dismissalDelay: .milliseconds(50))

        viewModel.switchInput(Self.mic)
        XCTAssertNotNil(viewModel.statusMessage)

        try await Task.sleep(for: .milliseconds(250))

        XCTAssertNil(viewModel.statusMessage)
    }

    func testWarningStatusPersists() async throws {
        let switching = FakeSwitching()
        switching.error = AudioSwitchingError.deviceUnavailable("Headphones")
        let (viewModel, _, _) = makeViewModel(switching: switching, dismissalDelay: .milliseconds(50))

        viewModel.switchOutput(Self.headphones)
        XCTAssertTrue(viewModel.statusIsWarning)

        try await Task.sleep(for: .milliseconds(250))

        XCTAssertNotNil(viewModel.statusMessage)
    }

    // MARK: - App routing

    func testAddRouteDelegatesAndMirrorsRoutes() {
        let routeManager = FakeRouteManager()
        let viewModel = makeRoutingViewModel(routeManager: routeManager, processes: [Self.chrome])

        viewModel.addRoute(processID: 100, outputID: "hp")

        XCTAssertEqual(routeManager.addCalls.count, 1)
        XCTAssertEqual(routeManager.addCalls.first?.processID, 100)
        XCTAssertEqual(routeManager.addCalls.first?.outputID, "hp")
        XCTAssertEqual(routeManager.addCalls.first?.displayName, "com.google.Chrome")
        XCTAssertEqual(viewModel.activeRoutes.map(\.processID), [100])
        XCTAssertEqual(viewModel.statusMessage, "Routing com.google.Chrome → hp")
    }

    func testAddRouteSurfacesPreflightFailureAsWarning() {
        let routeManager = FakeRouteManager()
        routeManager.addResult = .failure(.duplicate)
        let viewModel = makeRoutingViewModel(routeManager: routeManager, processes: [Self.chrome])

        viewModel.addRoute(processID: 100, outputID: "hp")

        XCTAssertTrue(viewModel.statusIsWarning)
        XCTAssertEqual(viewModel.statusMessage, AddRouteError.duplicate.message)
        XCTAssertTrue(viewModel.activeRoutes.isEmpty)
    }

    func testAddRouteWithFailedTapStatusWarnsButKeepsRow() {
        let routeManager = FakeRouteManager()
        routeManager.addResult = .success(
            AppRoute(
                processID: 100, name: "Chrome", outputID: "hp", outputName: "Headphones",
                status: .failed("blocked — DRM?")))
        let viewModel = makeRoutingViewModel(routeManager: routeManager, processes: [Self.chrome])

        viewModel.addRoute(processID: 100, outputID: "hp")

        XCTAssertTrue(viewModel.statusIsWarning)
        XCTAssertEqual(viewModel.statusMessage, "blocked — DRM?")
        XCTAssertEqual(viewModel.activeRoutes.count, 1)
    }

    func testRemoveRouteDelegatesToRouteManager() {
        let routeManager = FakeRouteManager()
        let viewModel = makeRoutingViewModel(routeManager: routeManager, processes: [Self.chrome])
        viewModel.addRoute(processID: 100, outputID: "hp")
        let route = viewModel.activeRoutes[0]

        viewModel.removeRoute(route)

        XCTAssertEqual(routeManager.removedProcessIDs, [100])
        XCTAssertTrue(viewModel.activeRoutes.isEmpty)
    }

    func testRefreshReconcilesRoutesWithLiveProcesses() {
        let routeManager = FakeRouteManager()
        let viewModel = makeRoutingViewModel(routeManager: routeManager, processes: [Self.chrome])

        viewModel.refreshDevices()

        XCTAssertEqual(routeManager.reconcileCalls.last?.liveProcessIDs, [100])
    }

    func testTeardownStopsAllRoutes() {
        let routeManager = FakeRouteManager()
        let viewModel = makeRoutingViewModel(routeManager: routeManager)

        viewModel.teardownAudio()

        XCTAssertEqual(routeManager.stopAllCount, 1)
    }

    // MARK: - Fixtures

    private static let chrome = AudioProcess(
        audioObjectID: 100, processID: 100, bundleIdentifier: "com.google.Chrome", isRunningOutput: true)

    private func makeRoutingViewModel(
        routeManager: FakeRouteManager = FakeRouteManager(),
        processes: [AudioProcess] = []
    ) -> AudioViewModel {
        let provider = FakeDeviceProvider(devices: AudioViewModelTests.defaultDevices)
        let processProvider = FakeProcessProvider()
        processProvider.processes = processes
        let store = ProfileStore(profilesURL: tempDirectory.appendingPathComponent("profiles.json"))
        return AudioViewModel(
            audioDeviceService: provider,
            audioProcessService: processProvider,
            audioSwitchingService: FakeSwitching(),
            profileStore: store,
            routeManager: routeManager
        )
    }

    private static let speaker = AudioDevice(
        name: "MacBook Speakers", uid: "spk", audioObjectID: 1,
        isInput: false, isOutput: true, isDefaultOutput: true,
        deviceType: .builtIn, outputVolume: 0.5
    )
    private static let headphones = AudioDevice(
        name: "External Headphones", uid: "hp", audioObjectID: 2,
        isInput: false, isOutput: true, deviceType: .headphones
    )
    private static let mic = AudioDevice(
        name: "MacBook Microphone", uid: "mic", audioObjectID: 3,
        isInput: true, isOutput: false, isDefaultInput: true, deviceType: .builtIn
    )
    private static let defaultDevices = [speaker, headphones, mic]

    private func makeViewModel(
        devices: [AudioDevice] = AudioViewModelTests.defaultDevices,
        switching: FakeSwitching = FakeSwitching(),
        dismissalDelay: Duration = .seconds(3)
    ) -> (AudioViewModel, FakeDeviceProvider, FakeSwitching) {
        let provider = FakeDeviceProvider(devices: devices)
        let store = ProfileStore(profilesURL: tempDirectory.appendingPathComponent("profiles.json"))
        let viewModel = AudioViewModel(
            audioDeviceService: provider,
            audioProcessService: FakeProcessProvider(),
            audioSwitchingService: switching,
            profileStore: store,
            statusDismissalDelay: dismissalDelay
        )
        return (viewModel, provider, switching)
    }
}
