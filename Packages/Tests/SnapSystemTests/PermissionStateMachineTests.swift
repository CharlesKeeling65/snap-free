import XCTest
@testable import SnapSystem

final class PermissionStateMachineTests: XCTestCase {
    func test_resolveReturnsHybridWhenAllGranted() {
        let snapshot = PermissionSnapshot(screenRecording: .granted, accessibility: .granted)
        let result = PermissionStateMachine().resolve(snapshot)

        XCTAssertEqual(result.mode, .hybrid)
    }

    func test_resolveReturnsVisionOnlyWhenAccessibilityDenied() {
        let snapshot = PermissionSnapshot(screenRecording: .granted, accessibility: .denied)
        let result = PermissionStateMachine().resolve(snapshot)

        guard case .visionOnly(let reason) = result.mode else {
            return XCTFail("Expected visionOnly mode")
        }
        XCTAssertTrue(reason.contains("Accessibility"))
    }

    func test_resolveBlocksWhenScreenRecordingDenied() {
        let snapshot = PermissionSnapshot(screenRecording: .denied, accessibility: .granted)
        let result = PermissionStateMachine().resolve(snapshot)

        guard case .blocked(let reason) = result.mode else {
            return XCTFail("Expected blocked mode")
        }
        XCTAssertTrue(reason.contains("Screen Recording"))
    }
}
