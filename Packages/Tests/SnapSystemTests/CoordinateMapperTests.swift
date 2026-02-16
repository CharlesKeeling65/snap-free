import XCTest
@testable import SnapSystem
import CoreGraphics

final class CoordinateMapperTests: XCTestCase {
    func test_mapAXRectToImagePixelsWithScaleAndYAxisFlip() {
        let mapper = CoordinateMapper()
        let captureRect = CGRect(x: 100, y: 200, width: 500, height: 300)
        let axRect = CGRect(x: 200, y: 300, width: 100, height: 50)

        let mapped = mapper.mapAXRectToImageRect(axRect, captureRect: captureRect, imageScale: 2)

        XCTAssertEqual(mapped.origin.x, 200, accuracy: 0.001)
        XCTAssertEqual(mapped.origin.y, 300, accuracy: 0.001)
        XCTAssertEqual(mapped.width, 200, accuracy: 0.001)
        XCTAssertEqual(mapped.height, 100, accuracy: 0.001)
    }
}
