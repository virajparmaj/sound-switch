import SwiftUI

struct GradientDivider: View {
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        NeonPalette.orange.opacity(0),
                        NeonPalette.orange,
                        NeonPalette.yellow,
                        NeonPalette.green,
                        NeonPalette.cyan,
                        NeonPalette.purple.opacity(0),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 1)
            .opacity(0.75)
    }
}
