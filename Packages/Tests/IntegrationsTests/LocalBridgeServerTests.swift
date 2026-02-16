import Foundation
import XCTest
@testable import Integrations

final class LocalBridgeServerTests: XCTestCase {
    func test_tokenStorePersistsToken() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = try FileBridgeTokenStore(rootURL: root)

        let first = try store.loadToken()
        let second = try store.loadToken()

        XCTAssertEqual(first, second)
        XCTAssertFalse(first.isEmpty)
    }

    func test_localBridgeServerAcceptsPromptAndReturnsLatest() async throws {
        let port: UInt16 = 18765
        let tokenStore = InMemoryBridgeTokenStore(initialToken: "test-token")
        let server = LocalBridgeServer(port: port, tokenStore: tokenStore)
        try server.start()
        defer { server.stop() }

        try await Task.sleep(nanoseconds: 200_000_000)

        let baseURL = URL(string: "http://127.0.0.1:\(port)")!

        let pairData = try await URLSession.shared.data(from: baseURL.appendingPathComponent("v1/pair")).0
        let pairing = try JSONDecoder().decode(BridgePairing.self, from: pairData)
        XCTAssertEqual(pairing.token, "test-token")

        var post = URLRequest(url: baseURL.appendingPathComponent("v1/prompt"))
        post.httpMethod = "POST"
        post.setValue("application/json", forHTTPHeaderField: "Content-Type")
        post.setValue("Bearer test-token", forHTTPHeaderField: "Authorization")
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        post.httpBody = try encoder.encode(
            BridgePromptPayload(sessionID: "session-1", prompt: "Fix sidebar")
        )

        let (_, postResp) = try await URLSession.shared.data(for: post)
        XCTAssertEqual((postResp as? HTTPURLResponse)?.statusCode, 200)

        var get = URLRequest(url: baseURL.appendingPathComponent("v1/prompt/latest"))
        get.setValue("Bearer test-token", forHTTPHeaderField: "Authorization")

        let (latestData, latestResp) = try await URLSession.shared.data(for: get)
        XCTAssertEqual((latestResp as? HTTPURLResponse)?.statusCode, 200)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(BridgePromptPayload.self, from: latestData)
        XCTAssertEqual(payload.sessionID, "session-1")
        XCTAssertEqual(payload.prompt, "Fix sidebar")
    }
}
