import CoreGraphics

public protocol OCRRecognizing {
    func recognizeText(in image: CGImage, regions: [CGRect]) async throws -> [IndexedElement]
}

// Package-level safe default. Platform-specific OCR implementations can be
// provided by the app layer and injected into SmartScreenshotPipeline.
public struct NoopOCRRecognizer: OCRRecognizing {
    public init() {}

    public func recognizeText(in image: CGImage, regions: [CGRect]) async throws -> [IndexedElement] {
        _ = image
        _ = regions
        return []
    }
}
