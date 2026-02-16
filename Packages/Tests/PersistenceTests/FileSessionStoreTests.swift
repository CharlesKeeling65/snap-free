import XCTest
@testable import Persistence
import Core

final class FileSessionStoreTests: XCTestCase {
    func test_saveAndListSessions() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString, isDirectory: true)

        let store = try FileSessionStore(rootURL: root)
        let session = Session(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000042")!,
            createdAt: Date(timeIntervalSince1970: 0),
            appBundleID: "com.test.app",
            windowTitle: "Test Window",
            projectRoot: URL(fileURLWithPath: "/tmp/project"),
            capture: .init(rawImagePath: "raw.png", annotatedImagePath: "annotated.png", metadataPath: "metadata.json"),
            uiIndex: .init(elementsPath: "elements.json", sourceSummary: [.ax, .vision]),
            context: .init(chunksPath: "chunks.json", totalChunks: 2),
            prompt: .init(markdownPath: "prompt.md", jsonPath: "prompt.json"),
            outputs: []
        )

        try store.save(session)
        let listed = try store.list()

        XCTAssertEqual(listed.count, 1)
        XCTAssertEqual(listed[0].id, session.id)
        XCTAssertEqual(listed[0].uiIndex.sourceSummary, [.ax, .vision])
    }

    func test_listQueryFiltersByBundleAndProjectPathAndSortsByDateDesc() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString, isDirectory: true)

        let store = try FileSessionStore(rootURL: root)
        let older = makeSession(
            id: "00000000-0000-0000-0000-000000000001",
            createdAt: Date(timeIntervalSince1970: 100),
            appBundleID: "com.acme.cursor",
            projectRoot: "/tmp/project-a"
        )
        let newest = makeSession(
            id: "00000000-0000-0000-0000-000000000002",
            createdAt: Date(timeIntervalSince1970: 300),
            appBundleID: "com.acme.cursor",
            projectRoot: "/tmp/project-a/sub"
        )
        let otherApp = makeSession(
            id: "00000000-0000-0000-0000-000000000003",
            createdAt: Date(timeIntervalSince1970: 200),
            appBundleID: "com.apple.Safari",
            projectRoot: "/tmp/project-a"
        )

        try store.save(older)
        try store.save(newest)
        try store.save(otherApp)

        let filtered = try store.list(query: .init(
            appBundleID: "com.acme.cursor",
            projectRootPathPrefix: "/tmp/project-a",
            limit: 10
        ))

        XCTAssertEqual(filtered.map(\.id), [newest.id, older.id])
    }

    func test_listQueryLimitTruncatesResult() throws {
        let root = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = try FileSessionStore(rootURL: root)

        try store.save(makeSession(
            id: "00000000-0000-0000-0000-000000000010",
            createdAt: Date(timeIntervalSince1970: 10),
            appBundleID: "com.test.one",
            projectRoot: "/tmp/one"
        ))
        try store.save(makeSession(
            id: "00000000-0000-0000-0000-000000000011",
            createdAt: Date(timeIntervalSince1970: 11),
            appBundleID: "com.test.one",
            projectRoot: "/tmp/one"
        ))

        let listed = try store.list(query: .init(limit: 1))
        XCTAssertEqual(listed.count, 1)
        XCTAssertEqual(listed[0].id.uuidString, "00000000-0000-0000-0000-000000000011")
    }

    private func makeSession(id: String, createdAt: Date, appBundleID: String, projectRoot: String) -> Session {
        Session(
            id: UUID(uuidString: id)!,
            createdAt: createdAt,
            appBundleID: appBundleID,
            windowTitle: "Window",
            projectRoot: URL(fileURLWithPath: projectRoot),
            capture: .init(rawImagePath: "raw.png", annotatedImagePath: "annotated.png", metadataPath: "metadata.json"),
            uiIndex: .init(elementsPath: "elements.json", sourceSummary: [.ax]),
            context: .init(chunksPath: "chunks.json", totalChunks: 0),
            prompt: .init(markdownPath: "prompt.md", jsonPath: "prompt.json"),
            outputs: []
        )
    }
}
