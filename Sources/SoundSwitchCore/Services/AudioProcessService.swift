import CoreAudio
import Foundation

public final class AudioProcessService: @unchecked Sendable {
    private let systemObject = AudioObjectID(kAudioObjectSystemObject)

    public init() {}

    public func fetchAudioProcesses() throws -> [AudioProcess] {
        let processObjectIDs = try allProcessObjectIDs()

        return processObjectIDs.compactMap { processObjectID in
            guard let pid = pidProperty(processObjectID: processObjectID) else {
                return nil
            }

            return AudioProcess(
                audioObjectID: processObjectID,
                processID: Int32(pid),
                bundleIdentifier: stringProperty(
                    objectID: processObjectID,
                    selector: kAudioProcessPropertyBundleID,
                    scope: kAudioObjectPropertyScopeGlobal
                ),
                isRunningInput: boolProperty(
                    objectID: processObjectID,
                    selector: kAudioProcessPropertyIsRunningInput,
                    scope: kAudioObjectPropertyScopeGlobal
                ),
                isRunningOutput: boolProperty(
                    objectID: processObjectID,
                    selector: kAudioProcessPropertyIsRunningOutput,
                    scope: kAudioObjectPropertyScopeGlobal
                ),
                outputDeviceObjectIDs: audioObjectIDArrayProperty(
                    objectID: processObjectID,
                    selector: kAudioProcessPropertyDevices,
                    scope: kAudioDevicePropertyScopeOutput
                )
            )
        }
        .sorted { first, second in
            let firstName = first.bundleIdentifier ?? "\(first.processID)"
            let secondName = second.bundleIdentifier ?? "\(second.processID)"
            return firstName.localizedCaseInsensitiveCompare(secondName) == .orderedAscending
        }
    }

    public func fetchActiveOutputProcesses() throws -> [AudioProcess] {
        try fetchAudioProcesses().filter(\.isRunningOutput)
    }

    private func allProcessObjectIDs() throws -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyProcessObjectList,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0

        var status = AudioObjectGetPropertyDataSize(systemObject, &address, 0, nil, &dataSize)
        guard status == noErr else {
            throw AudioSwitchingError.coreAudioError(operation: "Fetch audio processes", status: status)
        }

        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        guard count > 0 else {
            return []
        }

        var processObjectIDs = [AudioObjectID](repeating: 0, count: count)
        status = AudioObjectGetPropertyData(systemObject, &address, 0, nil, &dataSize, &processObjectIDs)
        guard status == noErr else {
            throw AudioSwitchingError.coreAudioError(operation: "Read audio processes", status: status)
        }

        return processObjectIDs
    }

    private func pidProperty(processObjectID: AudioObjectID) -> pid_t? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioProcessPropertyPID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(processObjectID, &address) else {
            return nil
        }

        var pid = pid_t(0)
        var dataSize = UInt32(MemoryLayout<pid_t>.size)
        let status = AudioObjectGetPropertyData(processObjectID, &address, 0, nil, &dataSize, &pid)
        return status == noErr ? pid : nil
    }

    private func boolProperty(
        objectID: AudioObjectID,
        selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope
    ) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(objectID, &address) else {
            return false
        }

        var value: UInt32 = 0
        var dataSize = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(objectID, &address, 0, nil, &dataSize, &value)
        return status == noErr && value != 0
    }

    private func stringProperty(
        objectID: AudioObjectID,
        selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope
    ) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(objectID, &address) else {
            return nil
        }

        var value: Unmanaged<CFString>?
        var dataSize = UInt32(MemoryLayout<CFString>.size)
        let status = AudioObjectGetPropertyData(objectID, &address, 0, nil, &dataSize, &value)

        guard status == noErr, let value else {
            return nil
        }

        return value.takeRetainedValue() as String
    }

    private func audioObjectIDArrayProperty(
        objectID: AudioObjectID,
        selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope
    ) -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(objectID, &address) else {
            return []
        }

        var dataSize: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(objectID, &address, 0, nil, &dataSize)
        guard status == noErr else {
            return []
        }

        let count = Int(dataSize) / MemoryLayout<AudioObjectID>.size
        guard count > 0 else {
            return []
        }

        var values = [AudioObjectID](repeating: 0, count: count)
        status = AudioObjectGetPropertyData(objectID, &address, 0, nil, &dataSize, &values)
        return status == noErr ? values : []
    }
}
