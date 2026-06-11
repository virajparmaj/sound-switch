import SoundSwitchCore
import SwiftUI

extension DeviceType {
    /// Neon accent used for this device type's tag.
    var neonColor: Color {
        switch self {
        case .builtIn:
            NeonPalette.green
        case .headphones:
            NeonPalette.orange
        case .bluetooth:
            NeonPalette.cyan
        case .airplay:
            NeonPalette.pink
        case .virtual:
            NeonPalette.purple
        case .aggregate:
            NeonPalette.yellow
        case .unknown:
            NeonPalette.muted
        }
    }
}
