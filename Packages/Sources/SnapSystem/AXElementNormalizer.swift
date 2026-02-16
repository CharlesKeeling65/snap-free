import CoreGraphics
import Foundation

public struct AXRawElement: Equatable {
    public let role: String
    public let title: String?
    public let value: String?
    public let frame: CGRect?

    public init(role: String, title: String?, value: String?, frame: CGRect?) {
        self.role = role
        self.title = title
        self.value = value
        self.frame = frame
    }
}

public struct AXIndexedElement: Equatable {
    public let role: String
    public let frame: CGRect
    public let text: String

    public init(role: String, frame: CGRect, text: String) {
        self.role = role
        self.frame = frame
        self.text = text
    }
}

public struct AXElementNormalizer {
    private let interactiveRoles: Set<String> = [
        "AXButton", "AXTextField", "AXCheckBox", "AXLink", "AXMenuItem", "AXPopUpButton", "AXRadioButton"
    ]

    public init() {}

    public func normalize(_ rawElements: [AXRawElement], captureRect: CGRect, imageScale: CGFloat) -> [AXIndexedElement] {
        let mapper = CoordinateMapper()

        return rawElements
            .filter { interactiveRoles.contains($0.role) }
            .compactMap { raw in
                guard let frame = raw.frame, frame.width >= 4, frame.height >= 4 else {
                    return nil
                }
                let text = normalizedText(title: raw.title, value: raw.value)
                let mapped = mapper.mapAXRectToImageRect(frame, captureRect: captureRect, imageScale: imageScale)
                return AXIndexedElement(role: raw.role, frame: mapped, text: text)
            }
            .sorted {
                if $0.frame.minY == $1.frame.minY {
                    return $0.frame.minX < $1.frame.minX
                }
                return $0.frame.minY < $1.frame.minY
            }
    }

    private func normalizedText(title: String?, value: String?) -> String {
        let t = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty {
            return t
        }
        return (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
