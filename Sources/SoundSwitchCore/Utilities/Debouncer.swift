import Foundation

/// Coalesces rapid `schedule` calls into a single delayed action on the main
/// actor. Each new call cancels the previous pending action, so a burst of
/// CoreAudio change notifications results in one refresh rather than many.
@MainActor
public final class Debouncer {
    private let interval: Duration
    private var task: Task<Void, Never>?

    public init(interval: Duration) {
        self.interval = interval
    }

    public func schedule(_ action: @escaping @MainActor () -> Void) {
        task?.cancel()
        task = Task { [interval] in
            try? await Task.sleep(for: interval)
            guard !Task.isCancelled else {
                return
            }
            action()
        }
    }

    public func cancel() {
        task?.cancel()
        task = nil
    }
}
