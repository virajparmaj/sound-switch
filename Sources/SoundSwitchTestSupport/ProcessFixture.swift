import SoundSwitchCore

/// Shared `AudioProcess` builder for the XCTest suites and the Checks runner, so
/// fixture construction lives in one place instead of being copied per target.
public enum ProcessFixture {
    public static func make(
        processID: Int32,
        audioObjectID: UInt32 = 0,
        bundleIdentifier: String? = nil,
        isRunningOutput: Bool = true
    ) -> AudioProcess {
        AudioProcess(
            audioObjectID: audioObjectID == 0 ? UInt32(processID) : audioObjectID,
            processID: processID,
            bundleIdentifier: bundleIdentifier,
            isRunningOutput: isRunningOutput
        )
    }
}
