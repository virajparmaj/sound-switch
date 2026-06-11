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

    func fetchActiveOutputProcesses() throws -> [AudioProcess] {
        processes
    }
}
