import Foundation
import Network

public enum LocalBridgeServerError: Error {
    case alreadyRunning
    case notRunning
    case failedToStart
}

public final class LocalBridgeServer {
    private let host: String
    private let port: UInt16
    private let tokenStore: BridgeTokenStoring
    private let stateQueue = DispatchQueue(label: "snapfree.bridge.state")

    private var listener: NWListener?
    private var tokenCache: String?
    private var latestPayload: BridgePromptPayload?

    public init(host: String = "127.0.0.1", port: UInt16 = 8765, tokenStore: BridgeTokenStoring) {
        self.host = host
        self.port = port
        self.tokenStore = tokenStore
    }

    public var endpoint: URL {
        URL(string: "http://\(host):\(port)")!
    }

    public func currentToken() throws -> String {
        try stateQueue.sync {
            if let tokenCache {
                return tokenCache
            }
            let token = try tokenStore.loadToken()
            tokenCache = token
            return token
        }
    }

    public func start() throws {
        try stateQueue.sync {
            if listener != nil {
                throw LocalBridgeServerError.alreadyRunning
            }

            let token = try tokenStore.loadToken()
            tokenCache = token

            guard let nwPort = NWEndpoint.Port(rawValue: port) else {
                throw LocalBridgeServerError.failedToStart
            }

            let listener = try NWListener(using: .tcp, on: nwPort)
            listener.newConnectionHandler = { [weak self] connection in
                self?.handleConnection(connection)
            }
            listener.start(queue: DispatchQueue.global(qos: .userInitiated))
            self.listener = listener
        }
    }

    public func stop() {
        stateQueue.sync {
            listener?.cancel()
            listener = nil
        }
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: DispatchQueue.global(qos: .userInitiated))
        receiveRequest(on: connection, buffer: Data())
    }

    private func receiveRequest(on connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self else { return }

            var merged = buffer
            if let data {
                merged.append(data)
            }

            if let request = HTTPRequest.parse(from: merged) {
                let response = self.route(request: request)
                connection.send(content: response.serialize(), completion: .contentProcessed { _ in
                    connection.cancel()
                })
                return
            }

            if isComplete || error != nil {
                let response = HTTPResponse(status: 400, body: Data("bad request".utf8), headers: ["Content-Type": "text/plain"])
                connection.send(content: response.serialize(), completion: .contentProcessed { _ in
                    connection.cancel()
                })
                return
            }

            self.receiveRequest(on: connection, buffer: merged)
        }
    }

    private func route(request: HTTPRequest) -> HTTPResponse {
        switch (request.method, request.path) {
        case ("GET", "/health"):
            return jsonResponse(["status": "ok"])
        case ("GET", "/v1/pair"):
            do {
                let pairing = BridgePairing(endpoint: endpoint.absoluteString, token: try currentToken())
                return jsonResponse(pairing)
            } catch {
                return jsonResponse(["error": "pair_failed"], status: 500)
            }
        case ("POST", "/v1/prompt"):
            guard isAuthorized(request: request) else {
                return unauthorized()
            }
            do {
                let payload = try JSONDecoder.bridge.decode(BridgePromptPayload.self, from: request.body)
                stateQueue.sync { latestPayload = payload }
                return jsonResponse(["status": "accepted"])
            } catch {
                return jsonResponse(["error": "invalid_payload"], status: 400)
            }
        case ("GET", "/v1/prompt/latest"):
            guard isAuthorized(request: request) else {
                return unauthorized()
            }
            let payload = stateQueue.sync { latestPayload }
            guard let payload else {
                return jsonResponse(["error": "not_found"], status: 404)
            }
            return jsonResponse(payload)
        default:
            return jsonResponse(["error": "not_found"], status: 404)
        }
    }

    private func isAuthorized(request: HTTPRequest) -> Bool {
        guard let auth = request.headers["authorization"] else { return false }
        guard auth.hasPrefix("Bearer ") else { return false }
        let token = String(auth.dropFirst("Bearer ".count)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let expected = try? currentToken() else { return false }
        return token == expected
    }

    private func unauthorized() -> HTTPResponse {
        jsonResponse(["error": "unauthorized"], status: 401)
    }

    private func jsonResponse<T: Encodable>(_ payload: T, status: Int = 200) -> HTTPResponse {
        let data = (try? JSONEncoder.bridge.encode(payload)) ?? Data("{}".utf8)
        return HTTPResponse(status: status, body: data, headers: ["Content-Type": "application/json"])
    }
}

private struct HTTPRequest {
    let method: String
    let path: String
    let headers: [String: String]
    let body: Data

    static func parse(from rawData: Data) -> HTTPRequest? {
        guard let headerRange = rawData.range(of: Data("\r\n\r\n".utf8)) else {
            return nil
        }

        let headerData = rawData.subdata(in: 0..<headerRange.lowerBound)
        guard let headerText = String(data: headerData, encoding: .utf8) else {
            return nil
        }

        let lines = headerText.split(separator: "\r\n", omittingEmptySubsequences: false)
        guard let startLine = lines.first else { return nil }
        let startParts = startLine.split(separator: " ")
        guard startParts.count >= 2 else { return nil }

        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            let parts = line.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            headers[String(parts[0]).lowercased()] = String(parts[1]).trimmingCharacters(in: .whitespaces)
        }

        let bodyStart = headerRange.upperBound
        let contentLength = Int(headers["content-length"] ?? "0") ?? 0
        let availableBodyBytes = rawData.count - bodyStart
        guard availableBodyBytes >= contentLength else {
            return nil
        }

        let body = rawData.subdata(in: bodyStart..<(bodyStart + contentLength))
        return HTTPRequest(
            method: String(startParts[0]),
            path: String(startParts[1]),
            headers: headers,
            body: body
        )
    }
}

private struct HTTPResponse {
    let status: Int
    let body: Data
    let headers: [String: String]

    func serialize() -> Data {
        var response = "HTTP/1.1 \(status) \(statusText(status))\r\n"
        var mergedHeaders = headers
        mergedHeaders["Content-Length"] = String(body.count)
        mergedHeaders["Connection"] = "close"

        for (key, value) in mergedHeaders {
            response += "\(key): \(value)\r\n"
        }
        response += "\r\n"

        var data = Data(response.utf8)
        data.append(body)
        return data
    }

    private func statusText(_ code: Int) -> String {
        switch code {
        case 200: return "OK"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 404: return "Not Found"
        case 500: return "Internal Server Error"
        default: return "Unknown"
        }
    }
}

private extension JSONDecoder {
    static var bridge: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

private extension JSONEncoder {
    static var bridge: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}
