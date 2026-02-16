import XCTest
import CoreGraphics
@testable import SnapVision

final class CloudVisionDetectorTests: XCTestCase {
    func test_cloudDetectorBuildsAuthorizedRequestAndParsesElements() async throws {
        let capture = RequestCapture()

        let detector = CloudVisionDetector(
            configuration: .init(endpoint: URL(string: "https://api.example.com/detect")!, apiKey: "secret-token"),
            transport: { request in
                await capture.set(request)
                let body = """
                {
                  "elements": [
                    {"role":"button","x":10,"y":20,"width":120,"height":40,"text":"Save","confidence":0.91}
                  ]
                }
                """.data(using: .utf8)!
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (body, response)
            }
        )

        let result = try await detector.detectElements(in: Self.makeImage())

        let capturedRequest = await capture.get()
        XCTAssertEqual(capturedRequest?.value(forHTTPHeaderField: "Authorization"), "Bearer secret-token")
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].role, .button)
        XCTAssertEqual(result[0].text, "Save")
    }

    private static func makeImage() -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return context.makeImage()!
    }
}

private actor RequestCapture {
    private var request: URLRequest?

    func set(_ request: URLRequest) {
        self.request = request
    }

    func get() -> URLRequest? {
        request
    }
}
