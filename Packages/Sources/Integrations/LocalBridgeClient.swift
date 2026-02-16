import Foundation

public struct LocalBridgeClient {
    private let baseURL: URL
    private let tokenStore: BridgeTokenStoring
    private let session: URLSession

    public init(baseURL: URL, tokenStore: BridgeTokenStoring, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.tokenStore = tokenStore
        self.session = session
    }

    public func sendPrompt(_ payload: BridgePromptPayload) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("v1/prompt"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(try tokenStore.loadToken())", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder.bridge.encode(payload)

        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}

private extension JSONEncoder {
    static var bridge: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}
