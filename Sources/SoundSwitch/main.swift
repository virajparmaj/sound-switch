import AppKit

@MainActor
private final class ApplicationRunner {
    private let app = NSApplication.shared
    private let delegate = AppDelegate()

    func run() {
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

MainActor.assumeIsolated {
    ApplicationRunner().run()
}
