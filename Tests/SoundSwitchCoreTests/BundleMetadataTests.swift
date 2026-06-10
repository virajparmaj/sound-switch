import Foundation
import SoundSwitchCore
import XCTest

final class BundleMetadataTests: XCTestCase {
    func testInfoPlistDeclaresDocklessMacAppMetadata() throws {
        let plistURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Resources/Info.plist")
        let data = try Data(contentsOf: plistURL)
        let plist = try XCTUnwrap(
            PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        )

        XCTAssertEqual(plist["CFBundleIdentifier"] as? String, SoundSwitchConstants.bundleIdentifier)
        XCTAssertEqual(plist["CFBundleShortVersionString"] as? String, SoundSwitchConstants.version)
        XCTAssertEqual(plist["LSMinimumSystemVersion"] as? String, "15.0")
        XCTAssertEqual(plist["LSUIElement"] as? Bool, true)
    }
}
