import CoreGraphics

public enum IndexedRole: String, Codable, Equatable {
    case button
    case textField
    case link
    case checkbox
    case menuItem
    case image
    case unknown
}

public enum DetectionSource: String, Codable, Equatable {
    case ax
    case vision
    case ocr
    case hybrid
}

public struct IndexedElement: Equatable {
    public let role: IndexedRole
    public let frame: CGRect
    public let text: String
    public let source: DetectionSource
    public let confidence: Double

    public init(role: IndexedRole, frame: CGRect, text: String, source: DetectionSource, confidence: Double) {
        self.role = role
        self.frame = frame
        self.text = text
        self.source = source
        self.confidence = confidence
    }
}
