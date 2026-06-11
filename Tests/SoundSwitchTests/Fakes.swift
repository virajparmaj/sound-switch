import Foundation
import SoundSwitchCore

final class FakeDeviceProvider: AudioDeviceProviding, @unchecked Sendable {
    var devices: [AudioDevice]
    var fetchError: Error?
    var setVolumeError: Error?
    private(set) var setVolumeCalls: [(device: AudioDevice, value: Float)] = []

    init(devices: [AudioDevice] = []) {
        self.devices = devices
    }

    func fetchDevices(includeOfflineKnownDevices: Bool) throws -> [AudioDevice] {
        if let fetchError {
            throw fetchError
        }
        return devices
    }

    func setOutputVolume(_ device: AudioDevice, _ value: Float) throws {
        if let setVolumeError {
            throw setVolumeError
        }
        setVolumeCalls.append((device, value))
    }

    func startMonitoring(onChange: @escaping @Sendable () -> Void) {}

    func stopMonitoring() {}
}

final class FakeSwitching: AudioSwitching, @unchecked Sendable {
    private(set) var outputs: [AudioDevice] = []
    private(set) var inputs: [AudioDevice] = []
    var error: Error?

    func setDefaultOutput(_ device: AudioDevice) throws {
        if let error {
            throw error
        }
        outputs.append(device)
    }

    func setDefaultInput(_ device: AudioDevice) throws {
        if let error {
            throw error
        }
        inputs.append(device)
    }
}

final class FakeProcessProvider: AudioProcessProviding, @unchecked Sendable {
    var processes: [AudioProcess] = []

    func fetchAudioProcesses() throws -> [AudioProcess] {
        processes
    }

    func fetchActiveOutputProcesses() throws -> [AudioProcess] {
        processes.filter(\.isRunningOutput)
    }
}

@MainActor
final class FakeRouteManager: RouteManaging {
    private(set) var routes: [AppRoute] = []
    var addResult: Result<AppRoute, AddRouteError>?
    private(set) var addCalls: [(processID: Int32, displayName: String, outputID: String)] = []
    private(set) var removedProcessIDs: [Int32] = []
    private(set) var reconcileCalls: [(liveProcessIDs: Set<Int32>, devices: [AudioDevice])] = []
    private(set) var stopAllCount = 0

    func addRoute(
        processID: Int32,
        displayName: String,
        outputID: String,
        processes: [AudioProcess],
        devices: [AudioDevice]
    ) -> Result<AppRoute, AddRouteError> {
        addCalls.append((processID, displayName, outputID))
        let result =
            addResult
            ?? .success(
                AppRoute(
                    processID: processID, name: displayName, outputID: outputID,
                    outputName: outputID, status: .active))
        if case .success(let route) = result {
            routes.append(route)
        }
        return result
    }

    func removeRoute(processID: Int32) {
        removedProcessIDs.append(processID)
        routes.removeAll { $0.processID == processID }
    }

    func reconcile(liveProcessIDs: Set<Int32>, devices: [AudioDevice]) {
        reconcileCalls.append((liveProcessIDs, devices))
    }

    func stopAll() {
        stopAllCount += 1
        routes.removeAll()
    }
}
