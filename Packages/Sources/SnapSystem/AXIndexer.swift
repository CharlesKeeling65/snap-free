import CoreGraphics

public struct AXIndexedElement: Equatable {
    public let role: String
    public let frame: CGRect
    public let title: String

    public init(role: String, frame: CGRect, title: String) {
        self.role = role
        self.frame = frame
        self.title = title
    }
}

public protocol AXIndexing {
    func indexFrontmostWindow() async throws -> [AXIndexedElement]
}

public struct StubAXIndexer: AXIndexing {
    public init() {}

    public func indexFrontmostWindow() async throws -> [AXIndexedElement] {
        []
    }
}
