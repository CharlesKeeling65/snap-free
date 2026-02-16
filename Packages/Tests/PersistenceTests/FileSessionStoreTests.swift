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
}
