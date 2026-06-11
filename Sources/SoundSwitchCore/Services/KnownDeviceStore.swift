import Foundation

// `@unchecked Sendable`: stored `FileManager` is not `Sendable`, but it is only
// used for stateless, thread-safe file operations behind value-type inputs.
public final class KnownDeviceStore: @unchecked Sendable {
    public let devicesURL: URL
    private let fileManager: FileManager

    public init(
        devicesURL: URL? = nil,
        fileManager: FileManager = .default
    ) {
        self.fileManager = fileManager
        self.devicesURL = devicesURL ?? Self.defaultDevicesURL(fileManager: fileManager)
    }

    public func loadDevices() -> [AudioDevice] {
        guard fileManager.fileExists(atPath: devicesURL.path),
            let data = try? Data(contentsOf: devicesURL)
        else {
            return []
        }

        let decoder = JSONDecoder()
        return (try? decoder.decode([AudioDevice].self, from: data)) ?? []
    }

    /// Merges connected devices into the known-device set and persists it.
    ///
    /// Stored devices are normalized to their offline form so the file only
    /// changes when the set of known device identities changes — not on every
    /// volume tweak or default-device switch. Returns `true` when a write
    /// actually occurred.
    @discardableResult
    public func record(_ connectedDevices: [AudioDevice]) -> Bool {
        let persisted = loadDevices()

        var byID = Dictionary(uniqueKeysWithValues: persisted.map { ($0.id, $0.asUnavailable()) })
        for device in connectedDevices {
            byID[device.id] = device.asUnavailable()
        }

        let devices = byID.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        guard devices != persisted else {
            return false
        }

        do {
            try fileManager.createDirectory(
                at: devicesURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: nil
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = JSONEncoder.OutputFormatting([.prettyPrinted, .sortedKeys])
            let data = try encoder.encode(devices)
            try data.write(to: devicesURL, options: Data.WritingOptions.atomic)
            return true
        } catch {
            SoundSwitchLogger.log("Known device write failed: \(error.localizedDescription)")
            return false
        }
    }

    public static func defaultDevicesURL(fileManager: FileManager = .default) -> URL {
        let base =
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")

        return
            base
            .appendingPathComponent("SoundSwitch", isDirectory: true)
            .appendingPathComponent("known-devices.json")
    }
}
