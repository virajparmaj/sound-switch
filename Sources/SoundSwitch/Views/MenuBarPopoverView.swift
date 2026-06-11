import SoundSwitchCore
import SwiftUI

struct MenuBarPopoverView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        ZStack {
            NeonPalette.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header

                    if let statusMessage = viewModel.statusMessage {
                        statusBanner(statusMessage)
                    }

                    SystemSectionView(viewModel: viewModel)
                    AppRoutingView(viewModel: viewModel)
                    footer
                }
                .padding(16)
            }

            if viewModel.showSettings {
                SettingsView(viewModel: viewModel)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .frame(width: 380)
        .frame(maxHeight: 640)
        .preferredColorScheme(.dark)
        .tint(NeonPalette.cyan)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("SoundSwitch")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(NeonPalette.foreground)

            StatusDot(color: statusColor)

            Spacer()

            Text(viewModel.currentOutput?.name ?? "No output")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(NeonPalette.muted)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private var statusColor: Color {
        if viewModel.currentOutput == nil {
            return NeonPalette.yellow
        }

        let hasFailure = viewModel.activeRoutes.contains { route in
            if case .failed = route.status { return true }
            return false
        }
        return hasFailure ? NeonPalette.yellow : NeonPalette.green
    }

    private func statusBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            StatusDot(color: viewModel.statusIsWarning ? NeonPalette.yellow : NeonPalette.green)
            Text(message)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(viewModel.statusIsWarning ? NeonPalette.yellow : NeonPalette.green)
                .lineLimit(2)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            (viewModel.statusIsWarning ? NeonPalette.yellow : NeonPalette.green).opacity(0.08),
            in: RoundedRectangle(cornerRadius: 7)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(
                    (viewModel.statusIsWarning ? NeonPalette.yellow : NeonPalette.green).opacity(0.28), lineWidth: 0.7)
        )
    }

    private var footer: some View {
        HStack(spacing: 8) {
            NeonButton(title: "Refresh", systemImage: "arrow.clockwise", accent: NeonPalette.cyan) {
                viewModel.refreshDevices()
            }

            NeonButton(title: "Settings", systemImage: "gearshape", accent: NeonPalette.purple) {
                withAnimation(.easeOut(duration: 0.18)) {
                    viewModel.showSettings = true
                }
            }

            Spacer()

            NeonButton(title: "Quit", systemImage: "power", accent: NeonPalette.pink) {
                viewModel.quit()
            }
        }
    }
}
