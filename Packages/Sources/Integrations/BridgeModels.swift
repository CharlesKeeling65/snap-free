import Foundation

public struct BridgePromptPayload: Codable, Equatable {
    public let sessionID: String
    public let prompt: String
    public let createdAt: Date

    public init(sessionID: String, prompt: String, createdAt: Date = Date()) {
        self.sessionID = sessionID
        self.prompt = prompt
        self.createdAt = createdAt
    }
}

public struct BridgePairing: Codable, Equatable {
    public let endpoint: String
    public let token: String

    public init(endpoint: String, token: String) {
        self.endpoint = endpoint
        self.token = token
    }
}
