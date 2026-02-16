import XCTest
@testable import SnapVision
import CoreGraphics

final class FusionEngineV2Tests: XCTestCase {
    func test_fusionPrefersAXThenOCRThenVisionText() {
        let ax = IndexedElement(role: .button, frame: CGRect(x: 10, y: 10, width: 100, height: 30), text: "", source: .ax, confidence: 1)
        let vision = IndexedElement(role: .button, frame: CGRect(x: 12, y: 12, width: 100, height: 30), text: "VisionText", source: .vision, confidence: 0.7)
        let ocr = IndexedElement(role: .unknown, frame: CGRect(x: 11, y: 11, width: 100, height: 30), text: "OCRText", source: .ocr, confidence: 0.8)

        let result = FusionEngine(iouThreshold: 0.4).fuse(axElements: [ax], visionElements: [vision], ocrElements: [ocr])

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].text, "OCRText")
        XCTAssertEqual(result[0].source, .hybrid)
    }

    func test_fusionDeduplicatesHighlyOverlappingVisionElements() {
        let a = IndexedElement(role: .button, frame: CGRect(x: 40, y: 50, width: 120, height: 40), text: "Apply", source: .vision, confidence: 0.6)
        let b = IndexedElement(role: .button, frame: CGRect(x: 42, y: 52, width: 120, height: 40), text: "Apply", source: .vision, confidence: 0.9)

        let result = FusionEngine(iouThreshold: 0.5).fuse(axElements: [], visionElements: [a, b], ocrElements: [])

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].confidence, 0.9)
    }
}
