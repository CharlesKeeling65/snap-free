import AppKit
import Foundation
import SnapVision
import Vision

@MainActor
struct PlatformVisionOCRRecognizer: OCRRecognizing {
    func recognizeText(in image: CGImage, regions: [CGRect]) async throws -> [IndexedElement] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let observations = try await perform(request: request, image: image)
        let imageSize = CGSize(width: image.width, height: image.height)

        return observations.compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else {
                return nil
            }

            let rect = convertToImageRect(observation.boundingBox, imageSize: imageSize)
            if !regions.isEmpty {
                guard regions.contains(where: { $0.intersects(rect) }) else {
                    return nil
                }
            }

            return IndexedElement(
                role: .unknown,
                frame: rect,
                text: candidate.string,
                source: .ocr,
                confidence: Double(candidate.confidence)
            )
        }
    }

    private func perform(request: VNRecognizeTextRequest, image: CGImage) async throws -> [VNRecognizedTextObservation] {
        try await withCheckedThrowingContinuation { continuation in
            request.completionHandler = { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                continuation.resume(returning: observations)
            }

            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    private func convertToImageRect(_ normalized: CGRect, imageSize: CGSize) -> CGRect {
        let x = normalized.minX * imageSize.width
        let y = (1 - normalized.maxY) * imageSize.height
        let w = normalized.width * imageSize.width
        let h = normalized.height * imageSize.height
        return CGRect(x: x, y: y, width: w, height: h).integral
    }
}
