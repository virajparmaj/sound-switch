import SoundSwitchCore
import XCTest

final class MeetingAppDetectorTests: XCTestCase {
    func testRecognisesKnownMeetingApps() {
        XCTAssertTrue(MeetingAppDetector.isMeetingApp("us.zoom.xos"))
        XCTAssertTrue(MeetingAppDetector.isMeetingApp("com.microsoft.teams2"))
        XCTAssertTrue(MeetingAppDetector.isMeetingApp("com.tinyspeck.slackmacgap"))
        XCTAssertTrue(MeetingAppDetector.isMeetingApp("com.cisco.webexmeetingsapp"))
    }

    func testRejectsNonMeetingApps() {
        XCTAssertFalse(MeetingAppDetector.isMeetingApp("com.google.Chrome"))
        XCTAssertFalse(MeetingAppDetector.isMeetingApp("com.apple.Music"))
        XCTAssertFalse(MeetingAppDetector.isMeetingApp(nil))
        XCTAssertFalse(MeetingAppDetector.isMeetingApp(""))
    }
}
