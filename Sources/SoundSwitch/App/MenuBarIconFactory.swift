import AppKit

enum MenuBarIconFactory {
    static func makeIcon() -> NSImage? {
        let symbolNames = [
            "point.3.connected.trianglepath.dotted",
            "waveform.path",
            "speaker.wave.2.fill",
        ]

        let configuration = NSImage.SymbolConfiguration(pointSize: 16, weight: .semibold)

        for name in symbolNames {
            if let image = NSImage(systemSymbolName: name, accessibilityDescription: "SoundSwitch") {
                image.isTemplate = true
                return image.withSymbolConfiguration(configuration)
            }
        }

        return nil
    }
}
