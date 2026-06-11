import SwiftUI

struct BlackHoleView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        NeonCard(accent: viewModel.blackHoleDetected ? NeonPalette.purple : NeonPalette.yellow) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("BlackHole", systemImage: "recordingtape")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(NeonPalette.foreground)

                    Spacer()

                    NeonTag(
                        text: viewModel.blackHoleDetected ? "Detected" : "Not detected",
                        color: viewModel.blackHoleDetected ? NeonPalette.purple : NeonPalette.yellow
                    )
                }

                Text(
                    viewModel.blackHoleDetected
                        ? "Available for virtual routing and recording profiles."
                        : "Install BlackHole to make a virtual device available for recording and routing workflows."
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(NeonPalette.muted)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
