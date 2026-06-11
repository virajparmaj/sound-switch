import SoundSwitchCore
import SwiftUI

struct ExperimentalRoutingView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        NeonCard(accent: NeonPalette.pink) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Movie Split Mode", systemImage: "arrow.triangle.branch")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(NeonPalette.foreground)

                    Spacer()

                    NeonTag(text: "Not active", color: NeonPalette.yellow)
                }

                Text(
                    "Per-app routing is not currently active. macOS system output switching affects all apps. To route Chrome to TV while keeping other apps on Mac speakers, SoundSwitch needs a virtual audio routing backend such as BlackHole/Loopback or a custom driver."
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(NeonPalette.muted)
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 7) {
                    NeonTag(
                        text: viewModel.movieSplitModeStatus,
                        color: viewModel.virtualRoutingBackendDetected ? NeonPalette.purple : NeonPalette.yellow)
                    NeonTag(text: "Process-level only", color: NeonPalette.cyan)
                }

                if !viewModel.activeAudioProcesses.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Active audio apps")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(NeonPalette.foreground)
                            .textCase(.uppercase)

                        ForEach(viewModel.activeAudioProcesses.prefix(5)) { process in
                            HStack(spacing: 6) {
                                StatusDot(color: isChrome(process) ? NeonPalette.orange : NeonPalette.cyan, size: 6)
                                Text(viewModel.displayName(for: process))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(NeonPalette.foreground)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                if isChrome(process) {
                                    NeonTag(text: "Chrome candidate", color: NeonPalette.orange)
                                }
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    private func isChrome(_ process: AudioProcess) -> Bool {
        let bundleIdentifier = process.bundleIdentifier?.lowercased() ?? ""
        return bundleIdentifier.contains("google.chrome") || bundleIdentifier.contains("chromium")
    }
}
