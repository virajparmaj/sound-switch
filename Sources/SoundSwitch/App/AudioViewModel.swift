import AppKit
import Combine
import Foundation
import ServiceManagement
import SoundSwitchCore

@MainActor
final class AudioViewModel: ObservableObject {
    @Published private(set) var devices: [AudioDevice] = []
    @Published private(set) var profiles: [AudioProfile] = []
    @Published private(set) var activeAudioProcesses: [AudioProcess] = []
    @Published var statusMessage: String?
    @Published var statusIsWarning = false
    @Published var profileDraftName = ""
    @Published var profileDraftNotes = ""
    @Published var selectedFallbackOutputID: String?
    @Published var showSettings = false
    @Published var editingProfileID: UUID?
    @Published var editingProfileName = ""
    @Published var launchAtLogin = false
    @Published var pendingProfileDeletion: AudioProfile?
    @Published var showResetConfirmation = false
    @Published var experimentalRoutingEnabled = false
    @Published var splitModeTargetProcessID: Int32?
    @Published var splitModeOutputID: String?
    @Published private(set) var isSplitRoutingActive = false
    @Published private(set) var activeRoutes: [AppRoute] = []

    private var statusDismissalTask: Task<Void, Never>?
    private let statusDismissalDelay: Duration

    private let audioDeviceService: any AudioDeviceProviding
    private let audioProcessService: any AudioProcessProviding
    private let audioSwitchingService: any AudioSwitching
    private let profileStore: ProfileStore
    private let processTapRouter = ProcessTapRouter()
    private let routeManager: any RouteManaging
    private let refreshDebouncer = Debouncer(interval: .milliseconds(200))

    init(
        audioDeviceService: any AudioDeviceProviding = AudioDeviceService(),
        audioProcessService: any AudioProcessProviding = AudioProcessService(),
        audioSwitchingService: any AudioSwitching = AudioSwitchingService(),
        profileStore: ProfileStore = ProfileStore(),
        routeManager: any RouteManaging = RouteManager(),
        statusDismissalDelay: Duration = .seconds(3)
    ) {
        self.audioDeviceService = audioDeviceService
        self.audioProcessService = audioProcessService
        self.audioSwitchingService = audioSwitchingService
        self.profileStore = profileStore
        self.routeManager = routeManager
        self.statusDismissalDelay = statusDismissalDelay

        launchAtLogin = SMAppService.mainApp.status == .enabled
        loadProfiles()
        refreshDevices()
        startAudioMonitoring()
    }

    var outputDevices: [AudioDevice] {
        devices.filter(\.isOutput)
    }

    var inputDevices: [AudioDevice] {
        devices.filter(\.isInput)
    }

    var currentOutput: AudioDevice? {
        devices.first(where: \.isDefaultOutput)
    }

    var currentInput: AudioDevice? {
        devices.first(where: \.isDefaultInput)
    }

    var blackHoleDetected: Bool {
        BlackHoleDetector.isInstalled(in: devices)
    }

    var blackHoleStatus: String {
        BlackHoleDetector.statusText(in: devices)
    }

    var virtualRoutingBackendDetected: Bool {
        devices.contains { device in
            device.deviceType == .virtual || device.deviceType == .aggregate
        }
    }

    var movieSplitModeStatus: String {
        if blackHoleDetected {
            "Backend candidate detected"
        } else if virtualRoutingBackendDetected {
            "Virtual device detected"
        } else {
            "No routing backend"
        }
    }

    var selectedFallbackOutput: AudioDevice? {
        guard let selectedFallbackOutputID else {
            return nil
        }

        return outputDevices.first { $0.id == selectedFallbackOutputID }
    }

    func refreshDevices() {
        do {
            devices = try audioDeviceService.fetchDevices()
            let allProcesses = (try? audioProcessService.fetchAudioProcesses()) ?? []
            activeAudioProcesses = allProcesses.filter(\.isRunningOutput)
            routeManager.reconcile(liveProcessIDs: Set(allProcesses.map(\.processID)), devices: devices)
            activeRoutes = routeManager.routes
            if selectedFallbackOutputID == nil {
                selectedFallbackOutputID = outputDevices.first(where: { !$0.isDefaultOutput && $0.isAvailable })?.id
            }
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func switchOutput(_ device: AudioDevice) {
        do {
            try audioSwitchingService.setDefaultOutput(device)
            setStatus("Output switched")
            refreshDevices()
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func switchInput(_ device: AudioDevice) {
        do {
            try audioSwitchingService.setDefaultInput(device)
            setStatus("Input switched")
            refreshDevices()
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func setOutputVolume(_ value: Float) {
        guard let output = currentOutput else {
            return
        }

        do {
            try audioDeviceService.setOutputVolume(output, value)
            refreshDevices()
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = enabled
            setStatus(enabled ? "Launch at login on" : "Launch at login off")
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            setWarning("Launch at login failed: \(error.localizedDescription)")
        }
    }

    func saveCurrentProfile() {
        let trimmedName = profileDraftName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmedName.isEmpty ? defaultProfileName() : trimmedName

        guard let output = currentOutput else {
            setWarning("No output selected")
            return
        }

        let input = currentInput
        let fallback = selectedFallbackOutput
        let trimmedNotes = profileDraftNotes.trimmingCharacters(in: .whitespacesAndNewlines)

        let profile = AudioProfile(
            name: name,
            outputDeviceName: output.name,
            outputDeviceUID: output.uid,
            inputDeviceName: input?.name,
            inputDeviceUID: input?.uid,
            fallbackOutputDeviceName: fallback?.name,
            fallbackOutputDeviceUID: fallback?.uid,
            notes: trimmedNotes.isEmpty ? nil : trimmedNotes
        )

        do {
            profiles = try profileStore.upsert(profile)
            profileDraftName = ""
            profileDraftNotes = ""
            setStatus("Profile saved")
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func applyProfile(_ profile: AudioProfile) {
        let resolution = ProfileResolver.resolve(profile: profile, devices: devices)

        guard let output = resolution.output else {
            setWarning(resolution.warning ?? "Device unavailable")
            return
        }

        do {
            try audioSwitchingService.setDefaultOutput(output)
            if let input = resolution.input {
                try audioSwitchingService.setDefaultInput(input)
            }
            refreshDevices()
            if let warning = resolution.warning {
                setWarning(warning)
            } else {
                setStatus("\(profile.name) applied")
            }
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func beginRename(_ profile: AudioProfile) {
        editingProfileID = profile.id
        editingProfileName = profile.name
    }

    func commitRename(_ profile: AudioProfile) {
        let trimmedName = editingProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            editingProfileID = nil
            editingProfileName = ""
            return
        }

        var updated = profile
        updated.name = trimmedName

        do {
            profiles = try profileStore.upsert(updated)
            editingProfileID = nil
            editingProfileName = ""
            setStatus("Profile renamed")
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func deleteProfile(_ profile: AudioProfile) {
        do {
            profiles = try profileStore.delete(id: profile.id)
            setStatus("Profile deleted")
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func resetProfiles() {
        do {
            try profileStore.reset()
            profiles = []
            setStatus("Profiles reset")
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    func startSplitRouting() {
        guard let targetProcessID = splitModeTargetProcessID else {
            setWarning("Select an app to route")
            return
        }

        let resolvedOutputID =
            splitModeOutputID
            ?? outputDevices.first { !$0.isDefaultOutput && $0.isAvailable }?.id
        guard let outputID = resolvedOutputID else {
            setWarning("Select an output device")
            return
        }

        switch ProcessRoutePlanner.plan(
            targetProcessID: targetProcessID,
            outputDeviceID: outputID,
            processes: activeAudioProcesses,
            devices: devices
        ) {
        case .success(let plan):
            do {
                try processTapRouter.start(plan)
                isSplitRoutingActive = true
                setStatus("Routing \(plan.targetName) → \(plan.outputDeviceName)")
            } catch {
                isSplitRoutingActive = false
                setWarning(error.localizedDescription)
            }
        case .failure(let error):
            setWarning(error.localizedDescription)
        }
    }

    func stopSplitRouting() {
        processTapRouter.stop()
        isSplitRoutingActive = false
        setStatus("Split routing stopped")
    }

    func addRoute(processID: Int32, outputID: String) {
        let name =
            activeAudioProcesses
            .first { $0.processID == processID }
            .map(displayName(for:)) ?? "PID \(processID)"

        switch routeManager.addRoute(
            processID: processID, displayName: name, outputID: outputID,
            processes: activeAudioProcesses, devices: devices
        ) {
        case .success(let route):
            activeRoutes = routeManager.routes
            switch route.status {
            case .active:
                setStatus("Routing \(route.name) → \(route.outputName)")
            case .failed(let message):
                setWarning(message)
            }
        case .failure(let error):
            setWarning(error.message)
        }
    }

    func removeRoute(_ route: AppRoute) {
        routeManager.removeRoute(processID: route.processID)
        activeRoutes = routeManager.routes
        setStatus("Stopped \(route.name)")
    }

    func icon(for processID: Int32) -> NSImage? {
        NSWorkspace.shared.runningApplications
            .first { $0.processIdentifier == processID }?
            .icon
    }

    func teardownAudio() {
        processTapRouter.stop()
        routeManager.stopAll()
    }

    func quit() {
        teardownAudio()
        NSApplication.shared.terminate(nil)
    }

    func displayName(for process: AudioProcess) -> String {
        let runningApp = NSWorkspace.shared.runningApplications.first { app in
            app.processIdentifier == process.processID
        }

        if let name = runningApp?.localizedName, !name.isEmpty {
            return name
        }

        if let bundleIdentifier = process.bundleIdentifier, !bundleIdentifier.isEmpty {
            return bundleIdentifier
        }

        return "PID \(process.processID)"
    }

    private func loadProfiles() {
        do {
            profiles = try profileStore.loadProfiles()
        } catch {
            setWarning(error.localizedDescription)
        }
    }

    private func startAudioMonitoring() {
        audioDeviceService.startMonitoring { [weak self] in
            Task { @MainActor in
                self?.refreshDebouncer.schedule { [weak self] in
                    self?.refreshDevices()
                }
            }
        }
    }

    private func defaultProfileName() -> String {
        let base = "Profile"
        let number = profiles.count + 1
        return "\(base) \(number)"
    }

    private func setStatus(_ message: String) {
        statusMessage = message
        statusIsWarning = false
        scheduleStatusDismissal()
    }

    private func setWarning(_ message: String) {
        statusDismissalTask?.cancel()
        statusDismissalTask = nil
        statusMessage = message
        statusIsWarning = true
    }

    private func scheduleStatusDismissal() {
        statusDismissalTask?.cancel()
        let delay = statusDismissalDelay
        statusDismissalTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else {
                return
            }
            self?.statusMessage = nil
        }
    }
}
