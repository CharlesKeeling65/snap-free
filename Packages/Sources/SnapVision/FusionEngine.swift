import CoreGraphics
import Foundation

public struct FusionEngine {
    private let iouThreshold: Double

    public init(iouThreshold: Double = 0.5) {
        self.iouThreshold = iouThreshold
    }

    public func fuse(axElements: [IndexedElement], visionElements: [IndexedElement]) -> [IndexedElement] {
        fuse(axElements: axElements, visionElements: visionElements, ocrElements: [])
    }

    public func fuse(axElements: [IndexedElement], visionElements: [IndexedElement], ocrElements: [IndexedElement]) -> [IndexedElement] {
        let dedupedAX = deduplicate(axElements)
        let dedupedVision = deduplicate(visionElements)
        let dedupedOCR = deduplicate(ocrElements)

        var usedVision = Set<Int>()
        var usedOCR = Set<Int>()
        var fused: [IndexedElement] = []

        // Merge AX with the most-overlapped Vision/OCR candidate first.
        for ax in dedupedAX {
            let bestVision = bestMatch(for: ax, in: dedupedVision, excluding: usedVision)
            let bestOCR = bestMatch(for: ax, in: dedupedOCR, excluding: usedOCR)

            if let bestVision {
                usedVision.insert(bestVision.index)
            }
            if let bestOCR {
                usedOCR.insert(bestOCR.index)
            }

            let frames = [ax.frame, bestVision?.element.frame, bestOCR?.element.frame].compactMap { $0 }
            let text = bestText(ax: ax.text, ocr: bestOCR?.element.text, vision: bestVision?.element.text)
            let source: DetectionSource = (bestVision != nil || bestOCR != nil) ? .hybrid : .ax
            let confidence = max(ax.confidence, max(bestVision?.element.confidence ?? 0, bestOCR?.element.confidence ?? 0))

            fused.append(
                IndexedElement(
                    role: ax.role,
                    frame: frames.reduce(ax.frame, { union($0, $1) }),
                    text: text,
                    source: source,
                    confidence: confidence
                )
            )
        }

        // Merge remaining Vision with OCR where available.
        for (index, vision) in dedupedVision.enumerated() where !usedVision.contains(index) {
            let bestOCR = bestMatch(for: vision, in: dedupedOCR, excluding: usedOCR)
            if let bestOCR {
                usedOCR.insert(bestOCR.index)
            }

            let text = bestText(ax: nil, ocr: bestOCR?.element.text, vision: vision.text)
            let frame = bestOCR.map { union(vision.frame, $0.element.frame) } ?? vision.frame
            let source: DetectionSource = bestOCR == nil ? .vision : .hybrid
            let confidence = max(vision.confidence, bestOCR?.element.confidence ?? 0)

            fused.append(
                IndexedElement(role: vision.role, frame: frame, text: text, source: source, confidence: confidence)
            )
        }

        // Preserve OCR-only detections as a fallback.
        for (index, ocr) in dedupedOCR.enumerated() where !usedOCR.contains(index) {
            fused.append(IndexedElement(role: ocr.role, frame: ocr.frame, text: ocr.text, source: .ocr, confidence: ocr.confidence))
        }

        return deduplicate(fused).sorted {
            if $0.frame.minY == $1.frame.minY {
                return $0.frame.minX < $1.frame.minX
            }
            return $0.frame.minY < $1.frame.minY
        }
    }

    private func bestMatch(for anchor: IndexedElement, in candidates: [IndexedElement], excluding used: Set<Int>) -> (index: Int, element: IndexedElement)? {
        var best: (Int, IndexedElement, Double)?

        for (index, candidate) in candidates.enumerated() where !used.contains(index) {
            let overlap = iou(anchor.frame, candidate.frame)
            guard overlap >= iouThreshold else { continue }

            if let current = best {
                if overlap > current.2 {
                    best = (index, candidate, overlap)
                }
            } else {
                best = (index, candidate, overlap)
            }
        }

        guard let best else { return nil }
        return (best.0, best.1)
    }

    private func bestText(ax: String?, ocr: String?, vision: String?) -> String {
        for candidate in [ax, ocr, vision] {
            let normalized = (candidate ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !normalized.isEmpty {
                return normalized
            }
        }
        return ""
    }

    private func deduplicate(_ elements: [IndexedElement]) -> [IndexedElement] {
        var result: [IndexedElement] = []
        let sorted = elements.sorted { $0.confidence > $1.confidence }

        for element in sorted {
            let duplicated = result.contains { existing in
                iou(existing.frame, element.frame) >= iouThreshold && existing.role == element.role
            }
            if !duplicated {
                result.append(element)
            }
        }

        return result
    }

    private func iou(_ lhs: CGRect, _ rhs: CGRect) -> Double {
        let intersection = lhs.intersection(rhs)
        if intersection.isNull || intersection.isEmpty {
            return 0
        }
        let intersectionArea = intersection.width * intersection.height
        let unionArea = (lhs.width * lhs.height) + (rhs.width * rhs.height) - intersectionArea
        guard unionArea > 0 else { return 0 }
        return intersectionArea / unionArea
    }

    private func union(_ lhs: CGRect, _ rhs: CGRect) -> CGRect {
        lhs.union(rhs)
    }
}
