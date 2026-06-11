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

/// Lists processes currently producing audio output. Abstracts `AudioProcessService`.
public protocol AudioProcessProviding: Sendable {
    func fetchActiveOutputProcesses() throws -> [AudioProcess]
}
