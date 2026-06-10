import SwiftUI

enum NeonPalette {
    static let background = Color(hex: 0x050505)
    static let panel = Color(hex: 0x0B0B10)
    static let card = Color(hex: 0x111118)
    static let cardRaised = Color(hex: 0x171720)
    static let foreground = Color(hex: 0xF6F3FF)
    static let muted = Color(hex: 0x9895A8)
    static let orange = Color(hex: 0xFF6A00)
    static let yellow = Color(hex: 0xFFE600)
    static let green = Color(hex: 0x39FF14)
    static let pink = Color(hex: 0xFF2BD6)
    static let cyan = Color(hex: 0x00F5FF)
    static let purple = Color(hex: 0x9D4DFF)

    static let routeGradient = LinearGradient(
        colors: [cyan, purple, pink],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let actionGradient = LinearGradient(
        colors: [orange, pink, purple],
        startPoint: .leading,
        endPoint: .trailing
    )
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255

        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
