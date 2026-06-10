import Foundation

public enum DeviceType: String, Codable, CaseIterable, Hashable, Sendable {
    case builtIn
    case headphones
    case bluetooth
    case airplay
    case virtual
    case aggregate
    case unknown

    public var displayName: String {
        switch self {
        case .builtIn:
            "Built-in"
        case .headphones:
            "Headphones"
        case .bluetooth:
            "Bluetooth"
        case .airplay:
            "AirPlay"
        case .virtual:
            "Virtual"
        case .aggregate:
            "Aggregate"
        case .unknown:
            "Device"
        }
    }
}
