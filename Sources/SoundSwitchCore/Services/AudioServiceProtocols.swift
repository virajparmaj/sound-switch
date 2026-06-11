import Foundation

/// Supplies audio devices and output-volume control, and reports CoreAudio
/// changes. Abstracts `AudioDeviceService` so the UI layer can be tested with
/// fakes instead of live CoreAudio.
public protocol AudioDeviceProviding: Sendable {
    func fetchDevices(includeOfflineKnownDevices: Bool) throws -> [AudioDevice]
    func setOutputVolume(_ device: AudioDevice, _ value: Float) throws
    func startMonitoring(onChange: @escaping @Sendable () -> Void)
    func stopMonitoring()
}

public extension AudioDeviceProviding {
    func fetchDevices() throws -> [AudioDevice] {
        try fetchDevices(includeOfflineKnownDevices: true)
    }
}

/// Sets the system default output/input device. Abstracts `AudioSwitchingService`.
public protocol AudioSwitching: Sendable {
    func setDefaultOutput(_ device: AudioDevice) throws
    func setDefaultInput(_ device: AudioDevice) throws
}

/// Lists audio processes. Abstracts `AudioProcessService`. `fetchAudioProcesses`
/// returns every process Core Audio knows about (used for route liveness, which
/// must survive a paused app); `fetchActiveOutputProcesses` is the subset
/// currently producing output (used for the "route an app" picker).
public protocol AudioProcessProviding: Sendable {
    func fetchAudioProcesses() throws -> [AudioProcess]
    func fetchActiveOutputProcesses() throws -> [AudioProcess]
}

public extension AudioProcessProviding {
    func fetchActiveOutputProcesses() throws -> [AudioProcess] {
        try fetchAudioProcesses().filter(\.isRunningOutput)
    }
}
