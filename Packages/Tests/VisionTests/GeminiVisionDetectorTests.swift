import XCTest
import CoreGraphics
@testable import SnapVision

final class GeminiVisionDetectorTests: XCTestCase {
    func test_geminiDetectorBuildsGenerateContentRequestAndParsesJsonPart() async throws {
        let capture = GeminiRequestCapture()

        let detector = GeminiVisionDetector(
            configuration: .init(
                apiKey: "gem-key",
                model: "gemini-2.5-flash",
                prompt: "Detect actionable UI elements"
            ),
            transport: { request in
                await capture.set(request)
                let payload = """
                {
                  "candidates": [
                    {
                      "content": {
                        "parts": [
                          {
                            "text": "{\\"elements\\":[{\\"role\\":\\"button\\",\\"x\\":12,\\"y\\":18,\\"width\\":100,\\"height\\":32,\\"text\\":\\"Apply\\",\\"confidence\\":0.88}]}"
                          }
                        ]
                      }
                    }
                  ]
                }
                """.data(using: .utf8)!
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (payload, response)
            }
        )

        let result = try await detector.detectElements(in: Self.makeImage())
        let request = await capture.get()

        XCTAssertEqual(request?.url?.absoluteString, "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent")
        XCTAssertEqual(request?.value(forHTTPHeaderField: "x-goog-api-key"), "gem-key")
        XCTAssertEqual(request?.httpMethod, "POST")
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].role, .button)
        XCTAssertEqual(result[0].text, "Apply")
    }

    private static func makeImage() -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return context.makeImage()!
    }
}

private actor GeminiRequestCapture {
    private var request: URLRequest?

    func set(_ request: URLRequest) {
        self.request = request
    }

    func get() -> URLRequest? {
        request
    }
}
