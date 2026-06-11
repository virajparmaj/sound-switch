import Foundation

public enum BlackHoleDetector {
    public static func isBlackHole(_ device: AudioDevice) -> Bool {
        let text = "\(device.name) \(device.uid)".lowercased()
        return text.contains("blackhole")
    }

    public static func isInstalled(in devices: [AudioDevice]) -> Bool {
        devices.contains(where: isBlackHole)
    }

    public static func statusText(in devices: [AudioDevice]) -> String {
        isInstalled(in: devices) ? "BlackHole detected" : "BlackHole not detected"
    }
}
