import Foundation

public protocol BridgeTokenStoring {
    func loadToken() throws -> String
    func rotateToken() throws -> String
}

public enum BridgeTokenStoreError: Error {
    case invalidRoot
}

public final class FileBridgeTokenStore: BridgeTokenStoring {
    private let fileManager: FileManager
    private let tokenURL: URL

    public init(rootURL: URL? = nil, fileManager: FileManager = .default) throws {
        self.fileManager = fileManager

        if let rootURL {
            self.tokenURL = rootURL.appendingPathComponent("bridge-token.txt")
        } else {
            guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
                throw BridgeTokenStoreError.invalidRoot
            }
            let root = appSupport
                .appendingPathComponent("snap-free", isDirectory: true)
                .appendingPathComponent("bridge", isDirectory: true)
            self.tokenURL = root.appendingPathComponent("bridge-token.txt")
        }

        try ensureParentDirectory()
    }

    public func loadToken() throws -> String {
        if fileManager.fileExists(atPath: tokenURL.path) {
            let token = try String(contentsOf: tokenURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
            if !token.isEmpty {
                return token
            }
        }

        let token = generateToken()
        try token.write(to: tokenURL, atomically: true, encoding: .utf8)
        return token
    }

    public func rotateToken() throws -> String {
        let token = generateToken()
        try token.write(to: tokenURL, atomically: true, encoding: .utf8)
        return token
    }

    private func ensureParentDirectory() throws {
        let parent = tokenURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: parent, withIntermediateDirectories: true)
    }

    private func generateToken() -> String {
        UUID().uuidString.replacingOccurrences(of: "-", with: "") + UUID().uuidString.replacingOccurrences(of: "-", with: "")
    }
}

public final class InMemoryBridgeTokenStore: BridgeTokenStoring {
    private var token: String

    public init(initialToken: String = UUID().uuidString.replacingOccurrences(of: "-", with: "")) {
        self.token = initialToken
    }

    public func loadToken() throws -> String {
        token
    }

    public func rotateToken() throws -> String {
        token = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        return token
    }
}
