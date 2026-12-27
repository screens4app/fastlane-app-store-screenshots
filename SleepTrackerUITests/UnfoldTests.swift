import XCTest

/// Not a test of the app: opens the iPhone Duo simulator, since simctl has no command for it (see ../capture.sh).
final class UnfoldTests: XCTestCase {
    @MainActor func testUnfold() throws {
        let hinge = try XCTUnwrap(XCUIDevice.shared.hinge, "This device does not fold")
        hinge.angle = .pi
    }
}
