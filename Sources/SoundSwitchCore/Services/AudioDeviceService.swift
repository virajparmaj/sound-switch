import AudioToolbox
import CoreAudio
import Dispatch
import Foundation

// `@unchecked Sendable` is justified: the only mutable state (`listenerBlocks`)
// is guarded by `listenerLock`, and all CoreAudio handles are value types.
public final class AudioDeviceService: @unchecked Sendable {
    private let knownDeviceStore: KnownDeviceStore
    private let systemObject = AudioObjectID(kAudioObjectSystemObject)
    private let callbackQueue = DispatchQueue(label: "SoundSwitch.CoreAudio.Callbacks")
    private let listenerLock = NSLock()
    private var listenerBlocks: [(AudioObjectPropertySelector, AudioObjectPropertyListenerBlock)] = []

    public init(knownDeviceStore: KnownDeviceStore = KnownDeviceStore()) {
        self.knownDeviceStore = knownDeviceStore
    }

    deinit {
        stopMonitoring()
    }

    public func fetchDevices(includeOfflineKnownDevices: Bool = true) throws -> [AudioDevice] {
        let connectedDevices = try fetchConnectedDevices()
        knownDeviceStore.record(connectedDevices)

        guard includeOfflineKnownDevices else {
            return connectedDevices
        }

        let connectedIDs = Set(connectedDevices.map(\.id))
        let offlineDevices =
            knownDeviceStore
            .loadDevices()
            .filter { !connectedIDs.contains($0.id) }
            .map { $0.asUnavailable() }

        return (connectedDevices + offlineDevices)
            .sorted { first, second in
                if first.isAvailable != second.isAvailable {
                    return first.isAvailable && !second.isAvailable
                }
                return first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
            }
    }

    public func outputDevices(from devices: [AudioDevice]) -> [AudioDevice] {
        devices.filter(\.isOutput)
    }

    public func inputDevices(from devices: [AudioDevice]) -> [AudioDevice] {
        devices.filter(\.isInput)
    }

    public func currentOutput(from devices: [AudioDevice]) -> AudioDevice? {
        devices.first(where: \.isDefaultOutput)
    }

    public func currentInput(from devices: [AudioDevice]) -> AudioDevice? {
        devices.first(where: \.isDefaultInput)
    }

    /// Sets the main output volume (0...1) for a device, if it exposes a
    /// settable virtual main volume. Throws `volumeUnsupported` for devices
    /// (e.g. aggregate / virtual) that have no adjustable volume.
    public func setOutputVolume(_ device: AudioDevice, _ value: Float) throws {
        guard device.isAvailable else {
            throw AudioSwitchingError.deviceUnavailable(device.name)
        }

        guard device.isOutput else {
            throw AudioSwitchingError.unsupportedDirection(device.name)
        }

        guard let deviceID = device.audioObjectID else {
            throw AudioSwitchingError.missingAudioObjectID(device.name)
        }

        var address = deviceAddress(
            kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            scope: kAudioDevicePropertyScopeOutput
        )

        var settable: DarwinBoolean = false
        let settableStatus = AudioObjectIsPropertySettable(deviceID, &address, &settable)
        guard settableStatus == noErr, settable.boolValue else {
            throw AudioSwitchingError.volumeUnsupported(device.name)
        }

        var clamped = Float32(min(max(value, 0), 1))
        let dataSize = UInt32(MemoryLayout<Float32>.size)
        let status = AudioObjectSetPropertyData(deviceID, &address, 0, nil, dataSize, &clamped)
        guard status == noErr else {
            throw AudioSwitchingError.coreAudioError(operation: "Set volume", status: status)
        }
    }

    public func startMonitoring(onChange: @escaping @Sendable () -> Void) {
        stopMonitoring()

        let selectors: [AudioObjectPropertySelector] = [
            kAudioHardwarePropertyDevices,
            kAudioHardwarePropertyDefaultOutputDevice,
            kAudioHardwarePropertyDefaultSystemOutputDevice,
            kAudioHardwarePropertyDefaultInputDevice,
        ]

        var registered: [(AudioObjectPropertySelector, AudioObjectPropertyListenerBlock)] = []
        for selector in selectors {
            var address = systemAddress(selector)
            let block: AudioObjectPropertyListenerBlock = { _, _ in
                onChange()
            }

            let status = AudioObjectAddPropertyListenerBlock(
                systemObject,
                &address,
                callbackQueue,
                block
            )

            if status == noErr {
                registered.append((selector, block))
            } else {
                SoundSwitchLogger.log("CoreAudio listener unavailable for \(selector): \(status)")
            }
        }

        listenerLock.lock()
        listenerBlocks = registered
        listenerLock.unlock()
    }

    public func stopMonitoring() {
        listenerLock.lock()
        let blocks = listenerBlocks
        listenerBlocks.removeAll()
        listenerLock.unlock()

        for (selector, block) in blocks {
            var address = systemAddress(selector)
            AudioObjectRemovePropertyListenerBlock(systemObject, &address, callbackQueue, block)
        }
    }

    private func fetchConnectedDevices() throws -> [AudioDevice] {
        let deviceIDs = try allAudioDeviceIDs()
        let defaultOutputID = defaultDeviceID(selector: kAudioHardwarePropertyDefaultOutputDevice)
        let defaultInputID = defaultDeviceID(selector: kAudioHardwarePropertyDefaultInputDevice)

        return deviceIDs.compactMap { deviceID in
            let isInput = hasStreams(deviceID: deviceID, scope: kAudioDevicePropertyScopeInput)
            let isOutput = hasStreams(deviceID: deviceID, scope: kAudioDevicePropertyScopeOutput)

            guard isInput || isOutput else {
                return nil
            }

            let name = stringProperty(deviceID: deviceID, selector: kAudioObjectPropertyName) ?? "Unknown Device"
            let uid = stringProperty(deviceID: deviceID, selector: kAudioDevicePropertyDeviceUID) ?? "\(deviceID)"
            let manufacturer = stringProperty(deviceID: deviceID, selector: kAudioObjectPropertyManufacturer)
            let transport = uint32Property(deviceID: deviceID, selector: kAudioDevicePropertyTransportType)
            let isDefaultOutput = deviceID == defaultOutputID
            let isDefaultInput = deviceID == defaultInputID

            return AudioDevice(
                name: name,
                uid: uid,
                audioObjectID: deviceID,
                isInput: isInput,
                isOutput: isOutput,
                isDefaultInput: isDefaultInput,
                isDefaultOutput: isDefaultOutput,
                deviceType: AudioDeviceClassifier.classify(
                    name: name,
                    uid: uid,
                    transportType: transport,
                    manufacturer: manufacturer
                ),
                isAvailable: true,
                outputVolume: isOutput ? outputVolume(deviceID: deviceID) : nil
            )
        }
    }

    private func allAudioDeviceIDs() throws -> [AudioObjectID] {
        var address = systemAddress(kAudioHardwarePropertyDevices)
        var dataSize: UInt32 = 0

        var status = AudioObjectGetPropertyDataSize(systemObject, &address, 0, nil, &dataSize)
        guard status == noErr else {
            throw AudioSwitchingError.coreAudioError(operation: "Fetch devices", status: status)
        }

        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        guard count > 0 else {
            return []
        }

        var deviceIDs = [AudioObjectID](repeating: 0, count: count)
        status = AudioObjectGetPropertyData(systemObject, &address, 0, nil, &dataSize, &deviceIDs)
        guard status == noErr else {
            throw AudioSwitchingError.coreAudioError(operation: "Read devices", status: status)
        }

        return deviceIDs
    }

    private func defaultDeviceID(selector: AudioObjectPropertySelector) -> AudioObjectID? {
        var address = systemAddress(selector)
        var deviceID = AudioObjectID(kAudioObjectUnknown)
        var dataSize = UInt32(MemoryLayout<AudioObjectID>.size)

        let status = AudioObjectGetPropertyData(systemObject, &address, 0, nil, &dataSize, &deviceID)
        guard status == noErr, deviceID != kAudioObjectUnknown else {
            return nil
        }

        return deviceID
    }

    private func hasStreams(deviceID: AudioObjectID, scope: AudioObjectPropertyScope) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &dataSize)
        guard status == noErr, dataSize > 0 else {
            return false
        }

        let rawPointer = UnsafeMutableRawPointer.allocate(
            byteCount: Int(dataSize),
            alignment: MemoryLayout<AudioBufferList>.alignment
        )
        defer {
            rawPointer.deallocate()
        }

        status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, rawPointer)
        guard status == noErr else {
            return false
        }

        let bufferList = rawPointer.bindMemory(to: AudioBufferList.self, capacity: 1)
        let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
        let channelCount = buffers.reduce(0) { $0 + Int($1.mNumberChannels) }

        return channelCount > 0
    }

    private func stringProperty(deviceID: AudioObjectID, selector: AudioObjectPropertySelector) -> String? {
        var address = deviceAddress(selector, scope: kAudioObjectPropertyScopeGlobal)
        guard AudioObjectHasProperty(deviceID, &address) else {
            return nil
        }

        var dataSize = UInt32(MemoryLayout<CFString>.size)
        var value: Unmanaged<CFString>?
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &value)

        guard status == noErr, let value else {
            return nil
        }

        return value.takeRetainedValue() as String
    }

    private func uint32Property(deviceID: AudioObjectID, selector: AudioObjectPropertySelector) -> UInt32? {
        var address = deviceAddress(selector, scope: kAudioObjectPropertyScopeGlobal)
        guard AudioObjectHasProperty(deviceID, &address) else {
            return nil
        }

        var value: UInt32 = 0
        var dataSize = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &value)

        return status == noErr ? value : nil
    }

    private func outputVolume(deviceID: AudioObjectID) -> Float? {
        var address = deviceAddress(
            kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            scope: kAudioDevicePropertyScopeOutput
        )

        guard AudioObjectHasProperty(deviceID, &address) else {
            return nil
        }

        var value: Float32 = 0
        var dataSize = UInt32(MemoryLayout<Float32>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &value)

        guard status == noErr else {
            return nil
        }

        return value
    }

    private func systemAddress(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    private func deviceAddress(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
    }
}
