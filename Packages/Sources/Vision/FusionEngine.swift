import CoreGraphics

public struct FusionEngine {
    private let iouThreshold: Double

    public init(iouThreshold: Double = 0.5) {
        self.iouThreshold = iouThreshold
    }

    public func fuse(axElements: [IndexedElement], visionElements: [IndexedElement]) -> [IndexedElement] {
        var usedVision = Set<Int>()
        var fused: [IndexedElement] = []

        for ax in axElements {
            var merged = ax
            for (index, vision) in visionElements.enumerated() where !usedVision.contains(index) {
                if iou(ax.frame, vision.frame) >= iouThreshold {
                    usedVision.insert(index)
                    merged = IndexedElement(
                        role: ax.role,
                        frame: union(ax.frame, vision.frame),
                        text: ax.text.isEmpty ? vision.text : ax.text,
                        source: .hybrid,
                        confidence: max(ax.confidence, vision.confidence)
                    )
                    break
                }
            }
            fused.append(merged)
        }

        for (index, vision) in visionElements.enumerated() where !usedVision.contains(index) {
            fused.append(vision)
        }

        return fused.sorted {
            if $0.frame.minY == $1.frame.minY {
                return $0.frame.minX < $1.frame.minX
            }
            return $0.frame.minY < $1.frame.minY
        }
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
