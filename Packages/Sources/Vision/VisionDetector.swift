import CoreGraphics

public protocol VisionDetecting {
    func detectElements(in image: CGImage) async throws -> [IndexedElement]
}

public struct StubVisionDetector: VisionDetecting {
    public init() {}

    public func detectElements(in image: CGImage) async throws -> [IndexedElement] {
        _ = image
        return []
    }
}
