import SwiftUI

struct NeonButton: View {
    let title: String
    let systemImage: String
    var accent: Color = NeonPalette.cyan
    var isProminent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .foregroundStyle(isProminent ? NeonPalette.background : accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(minHeight: 30)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(accent.opacity(isProminent ? 0 : 0.55), lineWidth: 0.8)
            )
        }
        .buttonStyle(.plain)
        .shadow(color: accent.opacity(isProminent ? 0.24 : 0.12), radius: isProminent ? 10 : 4)
    }

    private var background: some ShapeStyle {
        if isProminent {
            AnyShapeStyle(NeonPalette.actionGradient)
        } else {
            AnyShapeStyle(accent.opacity(0.08))
        }
    }
}
