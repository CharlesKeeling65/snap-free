import AppKit
import SnapVision

struct CapturePreviewRenderer {
    static func render(image: CGImage, elements: [IndexedElement]) -> NSImage {
        let size = NSSize(width: image.width, height: image.height)
        let nsImage = NSImage(cgImage: image, size: size)

        let annotated = NSImage(size: size)
        annotated.lockFocus()
        nsImage.draw(in: NSRect(origin: .zero, size: size))

        for (index, element) in elements.enumerated() {
            drawLabel(number: index + 1, frame: element.frame)
        }

        annotated.unlockFocus()
        return annotated
    }

    private static func drawLabel(number: Int, frame: CGRect) {
        let radius: CGFloat = 12
        let x = frame.minX
        let y = frame.maxY + 6
        let badgeRect = NSRect(x: x, y: y, width: radius * 2, height: radius * 2)

        NSColor.systemRed.setFill()
        NSBezierPath(ovalIn: badgeRect).fill()

        let text = "\(number)" as NSString
        let attrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.white,
            .font: NSFont.boldSystemFont(ofSize: 11)
        ]
        let textSize = text.size(withAttributes: attrs)
        let textRect = NSRect(
            x: badgeRect.midX - textSize.width / 2,
            y: badgeRect.midY - textSize.height / 2,
            width: textSize.width,
            height: textSize.height
        )
        text.draw(in: textRect, withAttributes: attrs)
    }
}
