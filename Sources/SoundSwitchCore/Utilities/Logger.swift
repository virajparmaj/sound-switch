import Foundation
import os

public enum SoundSwitchLogger {
    private static let logger = Logger(subsystem: SoundSwitchConstants.bundleIdentifier, category: "SoundSwitch")

    public static func log(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    public static func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
