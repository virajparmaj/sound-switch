import AudioToolbox
import CoreAudio
import Foundation

/// Experimental Core Audio process-tap router (macOS 14.2+). Taps a target
/// process, mutes it on its normal device, and plays the captured audio to a
/// chosen output via a private aggregate device — the basis of Movie Split Mode.
///
/// This is a best-effort prototype: the real-time IO path is verified manually,
/// and it carries latency / permission / AirPlay / protected-content caveats.
public final class ProcessTapRouter: ProcessTapRouting, @unchecked Sendable {
    private let lock = NSLock()
    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var ioProcID: AudioDeviceIOProcID?
    private var running = false

    public init() {}

    deinit {
        stop()
    }

    public var isRunning: Bool {
        lock.lock()
        defer { lock.unlock() }
        return running
    }

    public func start(_ plan: ProcessRoutePlan) throws {
        lock.lock()
        defer { lock.unlock() }

        teardownLocked()

        let description = CATapDescription(stereoMixdownOfProcesses: [plan.targetProcessObjectID])
        description.name = "SoundSwitch \(plan.targetName)"
        description.isPrivate = true
        description.muteBehavior = .mutedWhenTapped

        var newTapID = AudioObjectID(kAudioObjectUnknown)
        let tapStatus = AudioHardwareCreateProcessTap(description, &newTapID)
        guard tapStatus == noErr, newTapID != AudioObjectID(kAudioObjectUnknown) else {
            throw ProcessTapError.tapCreationFailed(tapStatus)
        }
        tapID = newTapID

        let tapUID = stringProperty(objectID: newTapID, selector: kAudioTapPropertyUID) ?? UUID().uuidString

        let aggregateUID = "com.virajparmaj.SoundSwitch.route.\(UUID().uuidString)"
        let aggregateDescription: [String: Any] = [
            kAudioAggregateDeviceNameKey: "SoundSwitch Route",
            kAudioAggregateDeviceUIDKey: aggregateUID,
            kAudioAggregateDeviceMainSubDeviceKey: plan.outputDeviceUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [
                [kAudioSubDeviceUIDKey: plan.outputDeviceUID]
            ],
            kAudioAggregateDeviceTapListKey: [
                [
                    kAudioSubTapDriftCompensationKey: true,
                    kAudioSubTapUIDKey: tapUID,
                ]
            ],
        ]

        var newAggregateID = AudioObjectID(kAudioObjectUnknown)
        let aggregateStatus = AudioHardwareCreateAggregateDevice(aggregateDescription as CFDictionary, &newAggregateID)
        guard aggregateStatus == noErr, newAggregateID != AudioObjectID(kAudioObjectUnknown) else {
            teardownLocked()
            throw ProcessTapError.aggregateCreationFailed(aggregateStatus)
        }
        aggregateID = newAggregateID

        var newProcID: AudioDeviceIOProcID?
        let ioStatus = AudioDeviceCreateIOProcIDWithBlock(&newProcID, newAggregateID, nil) {
            _, inputData, _, outputData, _ in
            let inputBuffers = UnsafeMutableAudioBufferListPointer(
                UnsafeMutablePointer(mutating: inputData)
            )
            let outputBuffers = UnsafeMutableAudioBufferListPointer(outputData)

            for index in 0..<min(inputBuffers.count, outputBuffers.count) {
                let input = inputBuffers[index]
                let output = outputBuffers[index]
                guard let source = input.mData, let destination = output.mData else {
                    continue
                }
                memcpy(destination, source, Int(min(input.mDataByteSize, output.mDataByteSize)))
            }
        }
        guard ioStatus == noErr, let newProcID else {
            teardownLocked()
            throw ProcessTapError.ioProcFailed(ioStatus)
        }
        ioProcID = newProcID

        let startStatus = AudioDeviceStart(newAggregateID, newProcID)
        guard startStatus == noErr else {
            teardownLocked()
            throw ProcessTapError.ioProcFailed(startStatus)
        }

        running = true
    }

    public func stop() {
        lock.lock()
        defer { lock.unlock() }
        teardownLocked()
    }

    private func teardownLocked() {
        if aggregateID != AudioObjectID(kAudioObjectUnknown), let ioProcID {
            AudioDeviceStop(aggregateID, ioProcID)
            AudioDeviceDestroyIOProcID(aggregateID, ioProcID)
        }
        ioProcID = nil

        if aggregateID != AudioObjectID(kAudioObjectUnknown) {
            AudioHardwareDestroyAggregateDevice(aggregateID)
            aggregateID = AudioObjectID(kAudioObjectUnknown)
        }

        if tapID != AudioObjectID(kAudioObjectUnknown) {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = AudioObjectID(kAudioObjectUnknown)
        }

        running = false
    }

    private func stringProperty(objectID: AudioObjectID, selector: AudioObjectPropertySelector) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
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
}
