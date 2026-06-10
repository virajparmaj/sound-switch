import SoundSwitchCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        NeonCard(accent: NeonPalette.purple) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Settings")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(NeonPalette.foreground)

                    Spacer()

                    Text("v\(SoundSwitchConstants.version)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(NeonPalette.muted)
                }

                settingRow(title: "Launch at login", value: "Placeholder", color: NeonPalette.yellow, disabled: true)
                settingRow(title: "BlackHole", value: viewModel.blackHoleDetected ? "Detected" : "Not detected", color: viewModel.blackHoleDetected ? NeonPalette.purple : NeonPalette.yellow)

                HStack(spacing: 8) {
                    NeonButton(title: "Refresh", systemImage: "arrow.clockwise", accent: NeonPalette.cyan) {
                        viewModel.refreshDevices()
                    }

                    NeonButton(title: "Reset Profiles", systemImage: "trash.slash", accent: NeonPalette.yellow) {
                        viewModel.resetProfiles()
                    }

                    Spacer()
                }

                Text("SoundSwitch is a local-only CoreAudio utility. Profiles are stored in Application Support as JSON.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(NeonPalette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func settingRow(title: String, value: String, color: Color, disabled: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(disabled ? NeonPalette.muted : NeonPalette.foreground)

            Spacer()

            NeonTag(text: value, color: color)
        }
    }
}
