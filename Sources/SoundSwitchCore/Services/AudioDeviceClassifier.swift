import CoreAudio
import Foundation

public enum AudioDeviceClassifier {
    public static func classify(
        name: String,
        uid: String,
        transportType: UInt32?,
        manufacturer: String? = nil
    ) -> DeviceType {
        let text = [name, uid, manufacturer ?? ""]
            .joined(separator: " ")
            .lowercased()

        if text.contains("blackhole")
            || text.contains("soundflower")
            || text.contains("loopback")
            || text.contains("vb-cable")
        {
            return .virtual
        }

        if text.contains("multi-output")
            || text.contains("multi output")
            || text.contains("aggregate")
        {
            return .aggregate
        }

        if let transportType {
            switch transportType {
            case kAudioDeviceTransportTypeBuiltIn:
                return .builtIn
            case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE:
                return .bluetooth
            case kAudioDeviceTransportTypeAirPlay:
                return .airplay
            case kAudioDeviceTransportTypeAggregate:
                return .aggregate
            case kAudioDeviceTransportTypeVirtual:
                return .virtual
            default:
                break
            }
        }

        if text.contains("airplay") || text.contains("tv") {
            return .airplay
        }

        if text.contains("airpods") || text.contains("bluetooth") {
            return .bluetooth
        }

        if text.contains("headphone")
            || text.contains("earpods")
            || text.contains("earbud")
            || text.contains("headset")
        {
            return .headphones
        }

        if text.contains("macbook")
            || text.contains("built-in")
            || text.contains("built in")
            || text.contains("internal")
        {
            return .builtIn
        }

        return .unknown
    }
}
