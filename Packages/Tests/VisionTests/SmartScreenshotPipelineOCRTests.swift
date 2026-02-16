import XCTest
import CoreGraphics
@testable import SnapVision
import SnapSystem

final class SmartScreenshotPipelineOCRTests: XCTestCase {
    func test_pipelineUsesOCRTextWhenVisionTextIsEmpty() async throws {
        let pipeline = SmartScreenshotPipeline(
            captureService: OCRMockCaptureService(),
            axIndexer: OCRMockAXIndexer(),
            visionDetector: OCRMockVisionDetector(),
            ocrRecognizer: OCRMockRecognizer(),
            fusionEngine: FusionEngine(iouThreshold: 0.4)
        )

        let result = try await pipeline.run(mode: .frontmostWindow)

        XCTAssertEqual(result.elements.count, 1)
        XCTAssertEqual(result.elements[0].text, "Save changes")
    }
}

private struct OCRMockCaptureService: ScreenCapturing {
    func capture(_ mode: CaptureMode) throws -> CaptureResult {
        _ = mode
        return CaptureResult(image: Self.makeImage(), captureRect: CGRect(x: 0, y: 0, width: 200, height: 100), imageScale: 2)
    }

    private static func makeImage() -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return context.makeImage()!
    }
}

private struct OCRMockAXIndexer: AXIndexing {
    func indexFrontmostWindow() async throws -> [AXIndexedElement] { [] }
}

private struct OCRMockVisionDetector: VisionDetecting {
    func detectElements(in image: CGImage) async throws -> [IndexedElement] {
        _ = image
        return [IndexedElement(role: .button, frame: CGRect(x: 8, y: 8, width: 100, height: 30), text: "", source: .vision, confidence: 0.8)]
    }
}

private struct OCRMockRecognizer: OCRRecognizing {
    func recognizeText(in image: CGImage, regions: [CGRect]) async throws -> [IndexedElement] {
        _ = image
        _ = regions
        return [IndexedElement(role: .unknown, frame: CGRect(x: 10, y: 10, width: 100, height: 30), text: "Save changes", source: .ocr, confidence: 0.9)]
    }
}
