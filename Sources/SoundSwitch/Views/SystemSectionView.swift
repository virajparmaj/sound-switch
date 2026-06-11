import SoundSwitchCore
import SwiftUI

/// The SYSTEM section: the default output and input every un-routed app uses.
/// Two tap-to-pick rows plus a compact volume slider for the current output.
struct SystemSectionView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("System")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(NeonPalette.foreground)
                .textCase(.uppercase)

            NeonCard(accent: NeonPalette.cyan, isSelected: true) {
                VStack(alignment: .leading, spacing: 12) {
                    deviceRow(
                        label: "Output",
                        accent: NeonPalette.cyan,
                        current: viewModel.currentOutput,
                        choices: viewModel.outputDevices.filter(\.isAvailable),
                        action: viewModel.switchOutput
                    )

                    if let volume = viewModel.currentOutput?.outputVolume {
                        VolumeSlider(value: volume) { viewModel.setOutputVolume($0) }
                    }

                    Rectangle()
                        .fill(NeonPalette.muted.opacity(0.16))
                        .frame(height: 1)

                    deviceRow(
                        label: "Input",
                        accent: NeonPalette.purple,
                        current: viewModel.currentInput,
                        choices: viewModel.inputDevices.filter(\.isAvailable),
                        action: viewModel.switchInput
                    )

                    Text("System-level — meeting apps pick their own mic.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(NeonPalette.muted)
                }
            }
        }
    }

    private func deviceRow(
        label: String,
        accent: Color,
        current: AudioDevice?,
        choices: [AudioDevice],
        action: @escaping (AudioDevice) -> Void
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(accent)
                .frame(width: 48, alignment: .leading)

            Menu {
                ForEach(choices) { device in
                    Button {
                        action(device)
                    } label: {
                        if device.id == current?.id {
                            Label(device.name, systemImage: "checkmark")
                        } else {
                            Text(device.name)
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(current?.name ?? "Not set")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(NeonPalette.foreground)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(NeonPalette.muted)

                    Spacer(minLength: 0)

                    if let current {
                        NeonTag(text: current.deviceType.displayName, color: current.deviceType.neonColor)
                    }
                }
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
        }
    }
}
