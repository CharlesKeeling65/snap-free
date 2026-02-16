import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct GeminiVisionConfiguration {
    public let apiKey: String
    public let model: String
    public let prompt: String
    public let baseURL: URL

    public init(
        apiKey: String,
        model: String = "gemini-2.5-flash",
        prompt: String = "Detect actionable UI elements and return structured JSON.",
        baseURL: URL = URL(string: "https://generativelanguage.googleapis.com/v1beta")!
    ) {
        self.apiKey = apiKey
        self.model = model
        self.prompt = prompt
        self.baseURL = baseURL
    }
}

public enum GeminiVisionDetectorError: Error {
    case encodeImageFailed
    case invalidStatusCode(Int)
    case noTextPart
    case invalidResponse
}

public struct GeminiVisionDetector: VisionDetecting {
    private let configuration: GeminiVisionConfiguration
    private let transport: VisionTransport

    public init(configuration: GeminiVisionConfiguration, transport: VisionTransport? = nil) {
        self.configuration = configuration
        self.transport = transport ?? { request in
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw GeminiVisionDetectorError.invalidResponse
            }
            return (data, http)
        }
    }

    public func detectElements(in image: CGImage) async throws -> [IndexedElement] {
        guard let pngData = encodePNG(image) else {
            throw GeminiVisionDetectorError.encodeImageFailed
        }

        let endpoint = configuration.baseURL
            .appendingPathComponent("models")
            .appendingPathComponent("\(configuration.model):generateContent")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-goog-api-key")

        let payload = GeminiGenerateContentRequest(
            contents: [
                .init(parts: [
                    .init(text: configuration.prompt, inlineData: nil),
                    .init(text: nil, inlineData: .init(mimeType: UTType.png.identifier, data: pngData.base64EncodedString()))
                ])
            ],
            generationConfig: .init(
                responseMimeType: "application/json",
                responseSchema: GeminiSchema.uiElementsSchema
            )
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await transport(request)
        guard (200..<300).contains(response.statusCode) else {
            throw GeminiVisionDetectorError.invalidStatusCode(response.statusCode)
        }

        let parsed = try JSONDecoder().decode(GeminiGenerateContentResponse.self, from: data)
        guard let partText = parsed.candidates
            .first?
            .content
            .parts
            .compactMap({ $0.text })
            .first
        else {
            throw GeminiVisionDetectorError.noTextPart
        }

        let elementPayload = try JSONDecoder().decode(GeminiElementPayload.self, from: Data(partText.utf8))
        return elementPayload.elements.map {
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

private enum GeminiSchema {
    static let uiElementsSchema: [String: AnyCodable] = [
        "type": .string("object"),
        "properties": .object([
            "elements": .object([
                "type": .string("array"),
                "items": .object([
                    "type": .string("object"),
                    "properties": .object([
                        "role": .object(["type": .string("string")]),
                        "x": .object(["type": .string("number")]),
                        "y": .object(["type": .string("number")]),
                        "width": .object(["type": .string("number")]),
                        "height": .object(["type": .string("number")]),
                        "text": .object(["type": .string("string")]),
                        "confidence": .object(["type": .string("number")])
                    ]),
                    "required": .array([
                        .string("role"), .string("x"), .string("y"), .string("width"), .string("height"), .string("text"), .string("confidence")
                    ])
                ])
            ])
        ]),
        "required": .array([.string("elements")])
    ]
}

private struct GeminiGenerateContentRequest: Encodable {
    let contents: [GeminiContent]
    let generationConfig: GeminiGenerationConfig
}

private struct GeminiContent: Encodable {
    let parts: [GeminiPart]
}

private struct GeminiPart: Encodable {
    let text: String?
    let inlineData: GeminiInlineData?

    enum CodingKeys: String, CodingKey {
        case text
        case inlineData = "inline_data"
    }
}

private struct GeminiInlineData: Encodable {
    let mimeType: String
    let data: String

    enum CodingKeys: String, CodingKey {
        case mimeType = "mime_type"
        case data
    }
}

private struct GeminiGenerationConfig: Encodable {
    let responseMimeType: String
    let responseSchema: [String: AnyCodable]

    enum CodingKeys: String, CodingKey {
        case responseMimeType
        case responseSchema
    }
}

private struct GeminiGenerateContentResponse: Decodable {
    let candidates: [GeminiCandidate]
}

private struct GeminiCandidate: Decodable {
    let content: GeminiResponseContent
}

private struct GeminiResponseContent: Decodable {
    let parts: [GeminiResponsePart]
}

private struct GeminiResponsePart: Decodable {
    let text: String?
}

private struct GeminiElementPayload: Decodable {
    let elements: [GeminiElement]
}

private struct GeminiElement: Decodable {
    let role: String
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let text: String
    let confidence: Double
}

private enum AnyCodable: Encodable {
    case string(String)
    case object([String: AnyCodable])
    case array([AnyCodable])

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value):
            try container.encode(value)
        case .object(let value):
            try container.encode(value)
        case .array(let value):
            try container.encode(value)
        }
    }
}
