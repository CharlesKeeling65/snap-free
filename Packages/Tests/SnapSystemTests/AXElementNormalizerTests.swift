import XCTest
@testable import SnapSystem
import CoreGraphics

final class AXElementNormalizerTests: XCTestCase {
    func test_normalizerKeepsInteractiveRolesAndFiltersTinyOrMissingFrames() {
        let normalizer = AXElementNormalizer()
        let captureRect = CGRect(x: 0, y: 0, width: 1000, height: 800)

        let input: [AXRawElement] = [
            .init(role: "AXButton", title: "Save", value: nil, frame: CGRect(x: 40, y: 60, width: 120, height: 36)),
            .init(role: "AXStaticText", title: "Label", value: nil, frame: CGRect(x: 20, y: 20, width: 60, height: 14)),
            .init(role: "AXTextField", title: nil, value: "query", frame: CGRect(x: 200, y: 120, width: 260, height: 30)),
            .init(role: "AXButton", title: "", value: nil, frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        ]

        let output = normalizer.normalize(input, captureRect: captureRect, imageScale: 1)

        XCTAssertEqual(output.count, 2)
        XCTAssertEqual(Set(output.map(\.role)), Set(["AXButton", "AXTextField"]))
        XCTAssertTrue(output.contains(where: { $0.text == "Save" }))
        XCTAssertTrue(output.contains(where: { $0.text == "query" }))
    }
}
