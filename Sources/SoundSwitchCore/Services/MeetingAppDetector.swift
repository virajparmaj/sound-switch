import Foundation

/// Recognises common meeting apps that pick their own mic and speaker in-app.
/// Used only to show a subtle "has its own audio settings" hint — these apps
/// rarely need a SoundSwitch output route.
public enum MeetingAppDetector {
    private static let identifiers: [String] = [
        "us.zoom.xos",
        "com.microsoft.teams",
        "com.microsoft.teams2",
        "com.tinyspeck.slackmacgap",
        "com.cisco.webexmeetingsapp",
    ]

    public static func isMeetingApp(_ bundleIdentifier: String?) -> Bool {
        guard let bundleIdentifier else {
            return false
        }

        let lowered = bundleIdentifier.lowercased()
        if identifiers.contains(where: { lowered == $0 || lowered.hasPrefix($0) }) {
            return true
        }

        return lowered.contains("zoom") || lowered.contains("webex")
    }
}
