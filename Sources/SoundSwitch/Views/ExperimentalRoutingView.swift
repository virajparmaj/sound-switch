import SoundSwitchCore
import SwiftUI

struct ExperimentalRoutingView: View {
    @ObservedObject var viewModel: AudioViewModel

    var body: some View {
        NeonCard(accent: NeonPalette.pink) {
            VStack(alignment: .leading, spacing: 10) {
                header

                Text(
                    "Experimental: taps a chosen app with a Core Audio process tap, mutes it on your speakers, "
                        + "and plays it to another output while every other app stays put. Expect added latency; "
                        + "AirPlay, DRM-protected audio, and a one-time audio-permission prompt may limit it."
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(NeonPalette.muted)
                .fixedSize(horizontal: false, vertical: true)

                enableToggle

                if viewModel.experimentalRoutingEnabled {
                    controls
                }

                HStack(spacing: 7) {
                    NeonTag(
                        text: viewModel.movieSplitModeStatus,
                        color: viewModel.virtualRoutingBackendDetected ? NeonPalette.purple : NeonPalette.yellow)
                    NeonTag(text: "Process-level only", color: NeonPalette.cyan)
                }

                activeApps
            }
        }
    }

    private var header: some View {
        HStack {
            Label("Movie Split Mode", systemImage: "arrow.triangle.branch")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(NeonPalette.foreground)

            Spacer()

            NeonTag(
                text: viewModel.isSplitRoutingActive ? "Active" : "Off",
                color: viewModel.isSplitRoutingActive ? NeonPalette.green : NeonPalette.yellow
            )
        }
    }

    private var enableToggle: some View {
        HStack {
            Text("Enable experimental routing")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(NeonPalette.foreground)

            Spacer()

            Toggle("Enable experimental routing", isOn: $viewModel.experimentalRoutingEnabled)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(NeonPalette.pink)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("App to route", selection: $viewModel.splitModeTargetProcessID) {
                Text("Select app").tag(Int32?.none)
                ForEach(viewModel.activeAudioProcesses) { process in
                    Text(viewModel.displayName(for: process)).tag(Int32?.some(process.processID))
                }
            }
            .pickerStyle(.menu)
            .font(.system(size: 12, weight: .medium))

            Picker("Send to", selection: $viewModel.splitModeOutputID) {
                Text("Other output").tag(String?.none)
                ForEach(viewModel.outputDevices.filter { $0.isAvailable && !$0.isDefaultOutput }) { device in
                    Text(device.name).tag(String?.some(device.id))
                }
            }
            .pickerStyle(.menu)
            .font(.system(size: 12, weight: .medium))

            if viewModel.isSplitRoutingActive {
                NeonButton(
                    title: "Stop Routing", systemImage: "stop.circle.fill",
                    accent: NeonPalette.pink, isProminent: true
                ) {
                    viewModel.stopSplitRouting()
                }
            } else {
                NeonButton(
                    title: "Start Routing", systemImage: "play.circle.fill",
                    accent: NeonPalette.pink, isProminent: true
                ) {
                    viewModel.startSplitRouting()
                }
            }
        }
    }

    @ViewBuilder private var activeApps: some View {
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

    private func isChrome(_ process: AudioProcess) -> Bool {
        let bundleIdentifier = process.bundleIdentifier?.lowercased() ?? ""
        return bundleIdentifier.contains("google.chrome") || bundleIdentifier.contains("chromium")
    }
}
