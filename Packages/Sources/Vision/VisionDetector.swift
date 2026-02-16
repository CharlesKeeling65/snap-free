import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public protocol VisionDetecting {
    func detectElements(in image: CGImage) async throws -> [IndexedElement]
}

public struct StubVisionDetector: VisionDetecting {
    public init() {}

    public func detectElements(in image: CGImage) async throws -> [IndexedElement] {
        _ = image
        return []
    }
}

public struct CloudVisionConfiguration {
    public let endpoint: URL
    public let apiKey: String

    public init(endpoint: URL, apiKey: String) {
        self.endpoint = endpoint
        self.apiKey = apiKey
    }
}

public enum CloudVisionDetectorError: Error {
    case encodeImageFailed
    case invalidResponse
    case invalidStatusCode(Int)
}

public typealias VisionTransport = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

public struct CloudVisionDetector: VisionDetecting {
    private let configuration: CloudVisionConfiguration
    private let transport: VisionTransport

    public init(configuration: CloudVisionConfiguration, transport: VisionTransport? = nil) {
        self.configuration = configuration
        self.transport = transport ?? { request in
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw CloudVisionDetectorError.invalidResponse
            }
            return (data, http)
        }
    }

    public func detectElements(in image: CGImage) async throws -> [IndexedElement] {
        guard let imageData = encodePNG(image) else {
            throw CloudVisionDetectorError.encodeImageFailed
        }

        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(configuration.apiKey)", forHTTPHeaderField: "Authorization")

        let payload = RequestPayload(imageBase64: imageData.base64EncodedString())
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await transport(request)
        guard (200..<300).contains(response.statusCode) else {
            throw CloudVisionDetectorError.invalidStatusCode(response.statusCode)
        }

        let decoded = try JSONDecoder().decode(ResponsePayload.self, from: data)
        return decoded.elements.map {
            IndexedElement(
                role: mapRole($0.role),
                frame: CGRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height),
                text: $0.text,
                source: .vision,
                confidence: $0.confidence
            )
        }
    }

    private func mapRole(_ role: String) -> IndexedRole {
        switch role.lowercased() {
        case "button": return .button
        case "textfield", "text_field", "input": return .textField
        case "checkbox": return .checkbox
        case "link": return .link
        case "menuitem", "menu_item": return .menuItem
        case "image": return .image
        default: return .unknown
        }
    }

    private func encodePNG(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }
        return data as Data
    }
}

private struct RequestPayload: Codable {
    let imageBase64: String
}

private struct ResponsePayload: Codable {
    let elements: [DetectedElement]
}

private struct DetectedElement: Codable {
    let role: String
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let text: String
    let confidence: Double
}
