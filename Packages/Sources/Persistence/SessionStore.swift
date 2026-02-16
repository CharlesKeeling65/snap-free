import Core
import Foundation

public struct SessionQuery: Equatable {
    public let appBundleID: String?
    public let projectRootPathPrefix: String?
    public let limit: Int?

    public init(
        appBundleID: String? = nil,
        projectRootPathPrefix: String? = nil,
        limit: Int? = nil
    ) {
        self.appBundleID = appBundleID
        self.projectRootPathPrefix = projectRootPathPrefix
        self.limit = limit
    }
}

public protocol SessionStoring {
    func save(_ session: Session) throws
    func list() throws -> [Session]
    func list(query: SessionQuery) throws -> [Session]
}

public enum SessionStoreError: Error {
    case invalidRoot
}

public final class FileSessionStore: SessionStoring {
    private let rootURL: URL
    private let sessionsIndexURL: URL
    private let fileManager: FileManager

    public init(
        rootURL: URL? = nil,
        fileManager: FileManager = .default
    ) throws {
        self.fileManager = fileManager

        if let rootURL {
            self.rootURL = rootURL
        } else {
            guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
                throw SessionStoreError.invalidRoot
            }
            self.rootURL = appSupport
                .appendingPathComponent("snap-free", isDirectory: true)
                .appendingPathComponent("sessions", isDirectory: true)
        }

        self.sessionsIndexURL = self.rootURL.appendingPathComponent("sessions-index.json")
        try ensureRootDirectory()
    }

    public func save(_ session: Session) throws {
        var sessions = try list()
        sessions.removeAll(where: { $0.id == session.id })
        sessions.insert(session, at: 0)

        let data = try JSONEncoder.pretty.encode(sessions)
        try data.write(to: sessionsIndexURL, options: .atomic)
    }

    public func list() throws -> [Session] {
        try list(query: .init())
    }

    public func list(query: SessionQuery) throws -> [Session] {
        guard fileManager.fileExists(atPath: sessionsIndexURL.path) else {
            return []
        }

        let data = try Data(contentsOf: sessionsIndexURL)
        let sessions = try JSONDecoder.snap.decode([Session].self, from: data)
        return apply(query: query, sessions: sessions)
    }

    private func ensureRootDirectory() throws {
        try fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
    }

    private func apply(query: SessionQuery, sessions: [Session]) -> [Session] {
        var filtered = sessions

        if let appBundleID = query.appBundleID, !appBundleID.isEmpty {
            filtered = filtered.filter { $0.appBundleID == appBundleID }
        }

        if let pathPrefix = query.projectRootPathPrefix, !pathPrefix.isEmpty {
            filtered = filtered.filter { session in
                guard let projectRoot = session.projectRoot?.path else { return false }
                return projectRoot.hasPrefix(pathPrefix)
            }
        }

        filtered.sort { lhs, rhs in
            if lhs.createdAt == rhs.createdAt {
                return lhs.id.uuidString > rhs.id.uuidString
            }
            return lhs.createdAt > rhs.createdAt
        }

        if let limit = query.limit, limit >= 0 {
            return Array(filtered.prefix(limit))
        }

        return filtered
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var snap: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
