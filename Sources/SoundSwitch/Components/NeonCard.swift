import SwiftUI

struct NeonCard<Content: View>: View {
    let accent: Color
    let isSelected: Bool
    let content: Content

    init(
        accent: Color = NeonPalette.cyan,
        isSelected: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.accent = accent
        self.isSelected = isSelected
        self.content = content()
    }

    var body: some View {
        content
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(NeonPalette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? accent.opacity(0.85) : accent.opacity(0.24), lineWidth: isSelected ? 1.2 : 0.7)
            )
            .shadow(color: isSelected ? accent.opacity(0.22) : .clear, radius: 10, x: 0, y: 0)
    }
}
