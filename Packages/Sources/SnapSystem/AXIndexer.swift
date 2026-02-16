import AppKit
import ApplicationServices
import CoreGraphics

public protocol AXIndexing {
    func indexFrontmostWindow() async throws -> [AXIndexedElement]
}

public struct StubAXIndexer: AXIndexing {
    public init() {}

    public func indexFrontmostWindow() async throws -> [AXIndexedElement] {
        []
    }
}

public final class AXIndexer: AXIndexing {
    private let normalizer: AXElementNormalizer
    private let maxElements: Int
    private let maxDepth: Int

    public init(normalizer: AXElementNormalizer = .init(), maxElements: Int = 120, maxDepth: Int = 12) {
        self.normalizer = normalizer
        self.maxElements = maxElements
        self.maxDepth = maxDepth
    }

    public func indexFrontmostWindow() async throws -> [AXIndexedElement] {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            return []
        }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        guard let windowElement = focusedOrMainWindow(from: appElement) else {
            return []
        }

        let captureRect = frame(of: windowElement) ?? (NSScreen.main?.frame ?? .zero)
        let imageScale = NSScreen.main?.backingScaleFactor ?? 2

        var raw: [AXRawElement] = []
        traverse(element: windowElement, depth: 0, out: &raw)
        return normalizer.normalize(Array(raw.prefix(maxElements)), captureRect: captureRect, imageScale: imageScale)
    }

    private func focusedOrMainWindow(from appElement: AXUIElement) -> AXUIElement? {
        if let focused: AXUIElement = copyAttribute(kAXFocusedWindowAttribute as CFString, from: appElement) {
            return focused
        }

        if let main: AXUIElement = copyAttribute(kAXMainWindowAttribute as CFString, from: appElement) {
            return main
        }

        if let windows: [AXUIElement] = copyAttribute(kAXWindowsAttribute as CFString, from: appElement) {
            return windows.first
        }

        return nil
    }

    private func traverse(element: AXUIElement, depth: Int, out: inout [AXRawElement]) {
        guard depth <= maxDepth, out.count < maxElements else {
            return
        }

        let role: String? = copyAttribute(kAXRoleAttribute as CFString, from: element)
        let title: String? = copyAttribute(kAXTitleAttribute as CFString, from: element)
        let value: String? = copyAttribute(kAXValueAttribute as CFString, from: element)
        let rect = frame(of: element)

        if let role {
            out.append(.init(role: role, title: title, value: value, frame: rect))
        }

        if let children: [AXUIElement] = copyAttribute(kAXChildrenAttribute as CFString, from: element) {
            for child in children where out.count < maxElements {
                traverse(element: child, depth: depth + 1, out: &out)
            }
        }
    }

    private func frame(of element: AXUIElement) -> CGRect? {
        guard let positionValue: AXValue = copyAttribute(kAXPositionAttribute as CFString, from: element),
              let sizeValue: AXValue = copyAttribute(kAXSizeAttribute as CFString, from: element) else {
            return nil
        }
        guard AXValueGetType(positionValue) == .cgPoint, AXValueGetType(sizeValue) == .cgSize else {
            return nil
        }
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(positionValue, .cgPoint, &origin),
              AXValueGetValue(sizeValue, .cgSize, &size) else {
            return nil
        }
        return CGRect(origin: origin, size: size)
    }

    private func copyAttribute<T>(_ attribute: CFString, from element: AXUIElement) -> T? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute, &value)
        guard result == .success, let value else {
            return nil
        }
        return value as? T
    }
}
