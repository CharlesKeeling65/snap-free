import CoreGraphics

public struct CoordinateMapper {
    public init() {}

    public func mapAXRectToImageRect(_ axRect: CGRect, captureRect: CGRect, imageScale: CGFloat) -> CGRect {
        guard captureRect.width > 0, captureRect.height > 0, imageScale > 0 else {
            return .zero
        }

        let x = (axRect.minX - captureRect.minX) * imageScale
        let y = (captureRect.maxY - axRect.maxY) * imageScale
        let width = axRect.width * imageScale
        let height = axRect.height * imageScale
        return CGRect(x: x, y: y, width: width, height: height).integral
    }
}
