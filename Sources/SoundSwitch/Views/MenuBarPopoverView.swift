import SoundSwitchCore
import SwiftUI

struct MenuBarPopoverView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        ZStack {
            NeonPalette.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    GradientDivider()

                    if let statusMessage = viewModel.statusMessage {
                        statusBanner(statusMessage)
                    }

                    CurrentRouteCard(viewModel: viewModel)

                    DeviceListView(
                        title: "Outputs",
                        devices: viewModel.outputDevices,
                        emptyMessage: "No output devices visible",
                        action: viewModel.switchOutput
                    )

                    DeviceListView(
                        title: "Inputs",
                        devices: viewModel.inputDevices,
                        emptyMessage: "No input devices visible",
                        action: viewModel.switchInput
                    )

                    ProfilesView(viewModel: viewModel)
                    BlackHoleView(viewModel: viewModel)
                    ExperimentalRoutingView(viewModel: viewModel)
                    footer

                    if viewModel.showSettings {
                        SettingsView(viewModel: viewModel)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding(16)
            }
        }
        .frame(width: 420)
        .frame(minHeight: 620, maxHeight: 720)
        .preferredColorScheme(.dark)
        .tint(NeonPalette.cyan)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("SoundSwitch")
                        .font(.system(size: 25, weight: .black, design: .rounded))
                        .foregroundStyle(NeonPalette.foreground)

                    NeonTag(text: "Live", color: NeonPalette.green)
                }

                Text(viewModel.currentOutput?.name ?? "No output selected")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NeonPalette.muted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(NeonPalette.routeGradient, lineWidth: 1.4)
                    .frame(width: 42, height: 42)
                    .shadow(color: NeonPalette.cyan.opacity(0.24), radius: 10)

                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(NeonPalette.routeGradient)
            }
            .accessibilityHidden(true)
        }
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

            NeonButton(title: "Settings", systemImage: "slider.horizontal.3", accent: NeonPalette.purple) {
                withAnimation(.easeOut(duration: 0.18)) {
                    viewModel.showSettings.toggle()
                }
            }

            Spacer()

            NeonButton(title: "Quit", systemImage: "power", accent: NeonPalette.pink) {
                viewModel.quit()
            }
        }
    }
}
