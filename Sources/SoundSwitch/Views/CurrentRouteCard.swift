import SoundSwitchCore
import SwiftUI

struct CurrentRouteCard: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        NeonCard(accent: NeonPalette.cyan, isSelected: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Current Route", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(NeonPalette.foreground)

                    Spacer()

                    StatusDot(color: viewModel.currentOutput == nil ? NeonPalette.yellow : NeonPalette.green)
                }

                routeLine(
                    title: "Output",
                    value: viewModel.currentOutput?.name ?? "No output selected",
                    color: NeonPalette.cyan,
                    device: viewModel.currentOutput
                )

                routeLine(
                    title: "Input",
                    value: viewModel.currentInput?.name ?? "No input selected",
                    color: NeonPalette.purple,
                    device: viewModel.currentInput
                )

                HStack(spacing: 8) {
                    NeonTag(
                        text: viewModel.blackHoleDetected ? "BlackHole detected" : "No BlackHole",
                        color: viewModel.blackHoleDetected ? NeonPalette.purple : NeonPalette.yellow
                    )

                    if let volume = viewModel.currentOutput?.outputVolume {
                        NeonTag(text: "\(Int((volume * 100).rounded()))% volume", color: NeonPalette.green)
                    }
                }
            }
        }
    }

    private func routeLine(title: String, value: String, color: Color, device: AudioDevice?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(color)
                .frame(width: 48, alignment: .leading)

            Text(value)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(NeonPalette.foreground)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer(minLength: 0)

            if let device {
                NeonTag(text: device.deviceType.displayName, color: tagColor(for: device.deviceType))
            }
        }
    }

    private func tagColor(for type: DeviceType) -> Color {
        switch type {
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
