import SoundSwitchCore
import SwiftUI

/// Full-cover settings panel over the popover: launch-at-login, BlackHole status,
/// profiles (a power feature, no longer on the front page), version, and the
/// local-only note.
struct SettingsView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        ZStack {
            NeonPalette.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    header

                    NeonCard(accent: NeonPalette.purple) {
                        VStack(alignment: .leading, spacing: 10) {
                            launchAtLoginRow
                            settingRow(
                                title: "BlackHole",
                                value: viewModel.blackHoleDetected ? "Detected" : "Not detected",
                                color: viewModel.blackHoleDetected ? NeonPalette.purple : NeonPalette.yellow)
                        }
                    }

                    ProfilesView(viewModel: viewModel)

                    Text(
                        "SoundSwitch is a local-only Core Audio utility. Profiles are stored in "
                            + "Application Support as JSON. Per-app output uses the native macOS 14.2+ "
                            + "process-tap API; input is system-level only."
                    )
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(NeonPalette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
        }
        .confirmationDialog(
            "Reset all profiles?",
            isPresented: $viewModel.showResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Reset all profiles", role: .destructive) {
                viewModel.resetProfiles()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.easeOut(duration: 0.18)) {
                    viewModel.showSettings = false
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(NeonPalette.cyan)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close settings")

            Text("Settings")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(NeonPalette.foreground)

            Spacer()

            Text("v\(SoundSwitchConstants.version)")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(NeonPalette.muted)
        }
    }

    private var launchAtLoginRow: some View {
        HStack {
            Text("Launch at login")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(NeonPalette.foreground)

            Spacer()

            Toggle(
                "Launch at login",
                isOn: Binding(
                    get: { viewModel.launchAtLogin },
                    set: { viewModel.setLaunchAtLogin($0) }
                )
            )
            .labelsHidden()
            .toggleStyle(.switch)
            .tint(NeonPalette.green)
        }
    }

    private func settingRow(title: String, value: String, color: Color) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(NeonPalette.foreground)

            Spacer()

            NeonTag(text: value, color: color)
        }
    }
}
