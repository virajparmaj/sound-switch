import Foundation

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

    public func record(_ connectedDevices: [AudioDevice]) {
        var byID = Dictionary(uniqueKeysWithValues: loadDevices().map { ($0.id, $0.asUnavailable()) })
        for device in connectedDevices {
            byID[device.id] = device
        }

        let devices = byID.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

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
        } catch {
            SoundSwitchLogger.log("Known device write failed: \(error.localizedDescription)")
        }
    }

    public static func defaultDevicesURL(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")

        return base
            .appendingPathComponent("SoundSwitch", isDirectory: true)
            .appendingPathComponent("known-devices.json")
    }
}
