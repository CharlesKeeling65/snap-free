import XCTest
@testable import Core

final class SessionTests: XCTestCase {
    func test_sessionStoresVisionModeAndArtifacts() {
        let session = Session(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            createdAt: Date(timeIntervalSince1970: 0),
            appBundleID: "com.apple.Safari",
            windowTitle: "Docs",
            projectRoot: URL(fileURLWithPath: "/tmp/project"),
            capture: CaptureArtifact(rawImagePath: "raw.png", annotatedImagePath: "ann.png", metadataPath: "meta.json"),
            uiIndex: UIIndexArtifact(elementsPath: "elements.json", sourceSummary: [.ax, .vision]),
            context: ContextArtifact(chunksPath: "chunks.json", totalChunks: 3),
            prompt: PromptArtifact(markdownPath: "optimized_prompt.md", jsonPath: "prompt.json"),
            outputs: []
        )

        XCTAssertEqual(session.uiIndex.sourceSummary, [.ax, .vision])
        XCTAssertEqual(session.context.totalChunks, 3)
    }
}
