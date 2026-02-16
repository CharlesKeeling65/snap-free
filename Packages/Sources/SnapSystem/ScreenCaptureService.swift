import AppKit
import CoreGraphics
import Foundation

public enum CaptureMode {
    case frontmostWindow
    case region(CGRect)
}

public struct CaptureResult {
    public let image: CGImage
    public let captureRect: CGRect
    public let imageScale: CGFloat

    public init(image: CGImage, captureRect: CGRect, imageScale: CGFloat) {
        self.image = image
        self.captureRect = captureRect
        self.imageScale = imageScale
    }
}

public protocol ScreenCapturing {
    func capture(_ mode: CaptureMode) throws -> CaptureResult
}

public enum ScreenCaptureError: Error {
    case frontmostAppUnavailable
    case windowUnavailable
    case imageUnavailable
}

public final class CGScreenCaptureService: ScreenCapturing {
    public init() {}

    public func capture(_ mode: CaptureMode) throws -> CaptureResult {
        switch mode {
        case .frontmostWindow:
            return try captureFrontmostWindow()
        case .region(let rect):
            return try captureRegion(rect)
        }
    }

    private func captureFrontmostWindow() throws -> CaptureResult {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            throw ScreenCaptureError.frontmostAppUnavailable
        }

        let infoList = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        guard let window = infoList.first(where: { info in
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  let layer = info[kCGWindowLayer as String] as? Int,
                  let alpha = info[kCGWindowAlpha as String] as? Double else {
                return false
            }
            return pid == app.processIdentifier && layer == 0 && alpha > 0
        }),
        let windowID = window[kCGWindowNumber as String] as? CGWindowID,
        let boundsDict = window[kCGWindowBounds as String] as? NSDictionary,
        let bounds = CGRect(dictionaryRepresentation: boundsDict) else {
            throw ScreenCaptureError.windowUnavailable
        }

        guard let image = CGWindowListCreateImage(bounds, .optionIncludingWindow, windowID, [.bestResolution, .boundsIgnoreFraming]) else {
            throw ScreenCaptureError.imageUnavailable
        }

        let scale = NSScreen.main?.backingScaleFactor ?? 2
        return CaptureResult(image: image, captureRect: bounds, imageScale: scale)
    }

    private func captureRegion(_ region: CGRect) throws -> CaptureResult {
        guard let image = CGWindowListCreateImage(region, .optionOnScreenOnly, kCGNullWindowID, [.bestResolution]) else {
            throw ScreenCaptureError.imageUnavailable
        }

        let scale = NSScreen.main?.backingScaleFactor ?? 2
        return CaptureResult(image: image, captureRect: region, imageScale: scale)
    }
}
