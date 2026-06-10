import SwiftUI

struct NeonTag: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(color)
            .lineLimit(1)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(color.opacity(0.1), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(color.opacity(0.42), lineWidth: 0.7)
            )
    }
}
