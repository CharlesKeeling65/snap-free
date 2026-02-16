import XCTest
import CoreGraphics
@testable import SnapVision
import SnapSystem

final class SmartScreenshotPipelineTests: XCTestCase {
    func test_pipelineFusesAXAndVisionElements() async throws {
        let capture = MockCaptureService()
        let ax = MockAXIndexer()
        let vision = MockVisionDetector()

        let pipeline = SmartScreenshotPipeline(
            captureService: capture,
            axIndexer: ax,
            visionDetector: vision,
            fusionEngine: FusionEngine(iouThreshold: 0.4)
        )

        let result = try await pipeline.run(mode: .frontmostWindow)

        XCTAssertEqual(result.elements.count, 1)
        XCTAssertEqual(result.elements[0].source, .hybrid)
        XCTAssertEqual(result.capture.captureRect.width, 200)
    }
}

private struct MockCaptureService: ScreenCapturing {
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

private struct MockAXIndexer: AXIndexing {
    func indexFrontmostWindow() async throws -> [AXIndexedElement] {
        [AXIndexedElement(role: "AXButton", frame: CGRect(x: 10, y: 10, width: 80, height: 30), text: "Save")]
    }
}

private struct MockVisionDetector: VisionDetecting {
    func detectElements(in image: CGImage) async throws -> [IndexedElement] {
        _ = image
        return [
            IndexedElement(
                role: .button,
                frame: CGRect(x: 12, y: 12, width: 80, height: 30),
                text: "",
                source: .vision,
                confidence: 0.9
            )
        ]
    }
}
