import Core
import Foundation

public protocol SessionStoring {
    func save(_ session: Session) throws
    func list() throws -> [Session]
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
        guard fileManager.fileExists(atPath: sessionsIndexURL.path) else {
            return []
        }

        let data = try Data(contentsOf: sessionsIndexURL)
        return try JSONDecoder.snap.decode([Session].self, from: data)
    }

    private func ensureRootDirectory() throws {
        try fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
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
