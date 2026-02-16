import XCTest
@testable import SnapVision
import CoreGraphics

final class FusionEngineTests: XCTestCase {
    func test_fusionEngineMergesOverlappingAXAndVisionElements() {
        let axElement = IndexedElement(
            role: .button,
            frame: CGRect(x: 100, y: 100, width: 120, height: 40),
            text: "Save",
            source: .ax,
            confidence: 1.0
        )

        let overlappingVision = IndexedElement(
            role: .button,
            frame: CGRect(x: 105, y: 105, width: 120, height: 40),
            text: "",
            source: .vision,
            confidence: 0.82
        )

        let separateVision = IndexedElement(
            role: .textField,
            frame: CGRect(x: 400, y: 120, width: 220, height: 36),
            text: "Search",
            source: .vision,
            confidence: 0.90
        )

        let fused = FusionEngine(iouThreshold: 0.4).fuse(
            axElements: [axElement],
            visionElements: [overlappingVision, separateVision]
        )

        XCTAssertEqual(fused.count, 2)
        XCTAssertEqual(fused[0].text, "Save")
        XCTAssertEqual(fused[0].source, .hybrid)
        XCTAssertEqual(fused[1].role, .textField)
    }
}
