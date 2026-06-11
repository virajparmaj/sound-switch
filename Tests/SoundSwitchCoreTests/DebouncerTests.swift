import Foundation
import SoundSwitchCore
import XCTest

@MainActor
final class DebouncerTests: XCTestCase {
    func testCoalescesRapidCallsIntoSingleAction() async throws {
        let debouncer = Debouncer(interval: .milliseconds(50))
        var count = 0

        for _ in 0..<5 {
            debouncer.schedule { count += 1 }
        }

        try await Task.sleep(for: .milliseconds(250))

        XCTAssertEqual(count, 1, "Rapid scheduling should collapse into one action")
    }

    func testCancelPreventsPendingAction() async throws {
        let debouncer = Debouncer(interval: .milliseconds(50))
        var count = 0

        debouncer.schedule { count += 1 }
        debouncer.cancel()

        try await Task.sleep(for: .milliseconds(150))

        XCTAssertEqual(count, 0, "Cancel should prevent the pending action from running")
    }
}
