import Foundation

// `@unchecked Sendable`: stored `FileManager` is not `Sendable`, but it is only
// used for stateless, thread-safe file operations behind value-type inputs.
public final class ProfileStore: @unchecked Sendable {
    public let profilesURL: URL
    private let fileManager: FileManager

    public init(
        profilesURL: URL? = nil,
        fileManager: FileManager = .default
    ) {
        self.fileManager = fileManager
        self.profilesURL = profilesURL ?? Self.defaultProfilesURL(fileManager: fileManager)
    }

    public func loadProfiles() throws -> [AudioProfile] {
        guard fileManager.fileExists(atPath: profilesURL.path) else {
            return []
        }

        do {
            let data = try Data(contentsOf: profilesURL)
            let decoder = JSONDecoder()
            return try decoder.decode([AudioProfile].self, from: data)
        } catch {
            throw AudioSwitchingError.storageFailed(error.localizedDescription)
        }
    }

    public func saveProfiles(_ profiles: [AudioProfile]) throws {
        do {
            try fileManager.createDirectory(
                at: profilesURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: nil
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = JSONEncoder.OutputFormatting([.prettyPrinted, .sortedKeys])
            let data = try encoder.encode(profiles)
            let options = Data.WritingOptions.atomic
            try data.write(to: profilesURL, options: options)
        } catch {
            throw AudioSwitchingError.storageFailed(error.localizedDescription)
        }
    }

    public func upsert(_ profile: AudioProfile) throws -> [AudioProfile] {
        var profiles = try loadProfiles()
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
        } else {
            profiles.append(profile)
        }
        try saveProfiles(profiles)
        return profiles
    }

    public func delete(id: UUID) throws -> [AudioProfile] {
        let profiles = try loadProfiles().filter { $0.id != id }
        try saveProfiles(profiles)
        return profiles
    }

    public func reset() throws {
        try saveProfiles([])
    }

    public static func defaultProfilesURL(fileManager: FileManager = .default) -> URL {
        let base =
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")

        return
            base
            .appendingPathComponent("SoundSwitch", isDirectory: true)
            .appendingPathComponent("profiles.json")
    }
}
