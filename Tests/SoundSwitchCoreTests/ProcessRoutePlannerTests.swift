import Foundation
import SoundSwitchCore
import SoundSwitchTestSupport
import XCTest

final class ProcessRoutePlannerTests: XCTestCase {
    func testPlansValidRoute() {
        let process = AudioProcess(
            audioObjectID: 42, processID: 1234,
            bundleIdentifier: "com.google.Chrome", isRunningOutput: true
        )
        let output = DeviceFixture.make(
            name: "Living Room TV", uid: "tv-uid", isOutput: true,
            type: .airplay, audioObjectID: 7
        )

        let result = ProcessRoutePlanner.plan(
            targetProcessID: 1234,
            outputDeviceID: output.id,
            processes: [process],
            devices: [output]
        )

        guard case .success(let plan) = result else {
            return XCTFail("Expected a valid plan")
        }
        XCTAssertEqual(plan.targetProcessObjectID, 42)
        XCTAssertEqual(plan.targetProcessID, 1234)
        XCTAssertEqual(plan.targetName, "com.google.Chrome")
        XCTAssertEqual(plan.outputDeviceObjectID, 7)
        XCTAssertEqual(plan.outputDeviceUID, "tv-uid")
        XCTAssertEqual(plan.outputDeviceName, "Living Room TV")
    }

    func testFailsWhenTargetMissing() {
        let output = DeviceFixture.make(name: "TV", uid: "tv", isOutput: true, audioObjectID: 7)

        let result = ProcessRoutePlanner.plan(
            targetProcessID: 999,
            outputDeviceID: output.id,
            processes: [],
            devices: [output]
        )

        XCTAssertEqual(result, .failure(.targetUnavailable))
    }

    func testFailsWhenOutputUnavailable() {
        let process = AudioProcess(
            audioObjectID: 42, processID: 1234,
            bundleIdentifier: "com.google.Chrome", isRunningOutput: true
        )
        let unavailable = DeviceFixture.make(
            name: "TV", uid: "tv", isOutput: true, isAvailable: false, audioObjectID: 7
        )

        let result = ProcessRoutePlanner.plan(
            targetProcessID: 1234,
            outputDeviceID: unavailable.id,
            processes: [process],
            devices: [unavailable]
        )

        XCTAssertEqual(result, .failure(.outputUnavailable))
    }
}
