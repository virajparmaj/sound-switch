import SoundSwitchCore
import SwiftUI

/// The APP ROUTING section: per-app output routes. Header with a caveats ⓘ and a
/// "+ Route an app" control, then one row per active route, or an empty-state hint.
struct AppRoutingView: View {
    @ObservedObject var viewModel: AudioViewModel

    @State private var isAdding = false
    @State private var showCaveats = false
    @State private var pendingProcessID: Int32?
    @State private var pendingOutputID: String?

    private var routableProcesses: [AudioProcess] {
        viewModel.activeAudioProcesses.filter { process in
            !viewModel.activeRoutes.contains { $0.processID == process.processID }
        }
    }

    private var routableOutputs: [AudioDevice] {
        viewModel.outputDevices.filter { $0.isAvailable && !$0.isDefaultOutput }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            if showCaveats {
                caveats
            }

            if isAdding {
                addPicker
            }

            if viewModel.activeRoutes.isEmpty {
                if !isAdding {
                    emptyState
                }
            } else {
                VStack(spacing: 7) {
                    ForEach(viewModel.activeRoutes) { route in
                        RouteRow(viewModel: viewModel, route: route)
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("App Routing")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(NeonPalette.foreground)
                .textCase(.uppercase)

            Button {
                withAnimation(.easeOut(duration: 0.15)) { showCaveats.toggle() }
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(showCaveats ? NeonPalette.cyan : NeonPalette.muted)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Per-app routing caveats")

            Spacer()

            Button {
                withAnimation(.easeOut(duration: 0.15)) {
                    isAdding.toggle()
                    if !isAdding { resetDraft() }
                }
            } label: {
                Label(isAdding ? "Cancel" : "Route an app", systemImage: isAdding ? "xmark" : "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isAdding ? NeonPalette.pink : NeonPalette.green)
            }
            .buttonStyle(.plain)
        }
    }

    private var caveats: some View {
        NeonCard(accent: NeonPalette.yellow) {
            VStack(alignment: .leading, spacing: 5) {
                caveat("One-time audio-permission prompt the first time")
                caveat("Adds slight latency")
                caveat("DRM-protected audio may be silent")
                caveat("AirPlay outputs may misbehave")
            }
        }
    }

    private func caveat(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            StatusDot(color: NeonPalette.yellow, size: 5)
                .padding(.top, 5)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(NeonPalette.muted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var addPicker: some View {
        NeonCard(accent: NeonPalette.green) {
            VStack(alignment: .leading, spacing: 8) {
                draftMenu(
                    placeholder: "Choose app",
                    title: pendingProcessID.flatMap(processName(for:)),
                    systemImage: "app.dashed"
                ) {
                    ForEach(routableProcesses) { process in
                        Button {
                            pendingProcessID = process.processID
                        } label: {
                            Text(appMenuLabel(for: process))
                        }
                    }
                }

                draftMenu(
                    placeholder: "Choose output",
                    title: pendingOutputID.flatMap(outputName(for:)),
                    systemImage: "hifispeaker"
                ) {
                    ForEach(routableOutputs) { device in
                        Button {
                            pendingOutputID = device.id
                        } label: {
                            Text(device.name)
                        }
                    }
                }

                NeonButton(
                    title: "Route", systemImage: "arrow.turn.down.right",
                    accent: NeonPalette.green, isProminent: true
                ) {
                    guard let processID = pendingProcessID, let outputID = pendingOutputID else {
                        return
                    }
                    viewModel.addRoute(processID: processID, outputID: outputID)
                    withAnimation(.easeOut(duration: 0.15)) {
                        isAdding = false
                        resetDraft()
                    }
                }
                .disabled(pendingProcessID == nil || pendingOutputID == nil)
                .opacity(pendingProcessID == nil || pendingOutputID == nil ? 0.5 : 1)
            }
        }
    }

    private func draftMenu(
        placeholder: String,
        title: String?,
        systemImage: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        Menu {
            content()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(NeonPalette.muted)
                Text(title ?? placeholder)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(title == nil ? NeonPalette.muted : NeonPalette.foreground)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(NeonPalette.muted)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(NeonPalette.background.opacity(0.72), in: RoundedRectangle(cornerRadius: 7))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
    }

    private var emptyState: some View {
        Text(
            "Everything follows System output. Route a specific app to send its sound elsewhere — "
                + "e.g. a movie to your monitor while calls stay on speakers."
        )
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(NeonPalette.muted)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 2)
    }

    private func appMenuLabel(for process: AudioProcess) -> String {
        let name = viewModel.displayName(for: process)
        return MeetingAppDetector.isMeetingApp(process.bundleIdentifier)
            ? "\(name) — has its own audio" : name
    }

    private func processName(for processID: Int32) -> String? {
        viewModel.activeAudioProcesses
            .first { $0.processID == processID }
            .map(viewModel.displayName(for:))
    }

    private func outputName(for outputID: String) -> String? {
        viewModel.outputDevices.first { $0.id == outputID }?.name
    }

    private func resetDraft() {
        pendingProcessID = nil
        pendingOutputID = nil
    }
}

/// One active or failed route: app icon + name → output, with a Stop control and
/// an inline failure caption when the tap could not start.
private struct RouteRow: View {
    @ObservedObject var viewModel: AudioViewModel
    let route: AppRoute

    var body: some View {
        HStack(spacing: 10) {
            icon

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(route.name)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(NeonPalette.foreground)
                        .lineLimit(1)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(NeonPalette.muted)

                    Text(route.outputName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(NeonPalette.cyan)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                if case .failed(let message) = route.status {
                    Text(message)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(NeonPalette.pink)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            Button {
                viewModel.removeRoute(route)
            } label: {
                Label("Stop", systemImage: "stop.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(NeonPalette.pink)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Stop routing \(route.name)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(routeAccent.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(routeAccent.opacity(0.32), lineWidth: 0.7)
        )
    }

    private var routeAccent: Color {
        if case .failed = route.status {
            return NeonPalette.pink
        }
        return NeonPalette.cyan
    }

    @ViewBuilder private var icon: some View {
        if let image = viewModel.icon(for: route.processID) {
            Image(nsImage: image)
                .resizable()
                .frame(width: 18, height: 18)
        } else {
            Image(systemName: "app.dashed")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(NeonPalette.muted)
                .frame(width: 18, height: 18)
        }
    }
}
