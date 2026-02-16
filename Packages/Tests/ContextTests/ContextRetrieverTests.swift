import Foundation
import XCTest
@testable import Context

final class ContextRetrieverTests: XCTestCase {
    func test_retrieveCombinesGitDiffAndRipgrepSnippets() {
        let retriever = ContextRetriever(
            gitProvider: MockGitProvider(),
            ripgrepProvider: MockRipgrepProvider()
        )

        let result = retriever.retrieve(
            query: .init(
                projectRoot: URL(fileURLWithPath: "/tmp/demo"),
                intent: "fix sidebar collapse animation",
                uiTerms: ["sidebar", "collapse"],
                maxChunks: 4,
                maxSnippetLength: 80
            )
        )

        XCTAssertEqual(result.branch, "feature/snap")
        XCTAssertEqual(result.snippets.first?.source, "git diff")
        XCTAssertTrue(result.relevantFiles.contains("Sources/App/Sidebar.swift"))
    }

    func test_retrieveDedupesAndRespectsMaxChunks() {
        let retriever = ContextRetriever(
            gitProvider: MockGitProvider(),
            ripgrepProvider: DupRipgrepProvider()
        )

        let result = retriever.retrieve(
            query: .init(
                projectRoot: URL(fileURLWithPath: "/tmp/demo"),
                intent: "fix sidebar",
                uiTerms: [],
                maxChunks: 2,
                maxSnippetLength: 200
            )
        )

        XCTAssertEqual(result.snippets.count, 2)
        XCTAssertEqual(Set(result.snippets.map(\.source)).count, 2)
    }
}

private struct MockGitProvider: GitContextProviding {
    func collect(projectRoot: URL) -> GitContext {
        GitContext(branch: "feature/snap", diff: "diff --git a/Sources/App/Sidebar.swift b/Sources/App/Sidebar.swift")
    }
}

private struct MockRipgrepProvider: RipgrepContextProviding {
    func search(projectRoot: URL, terms: [String], maxMatches: Int, maxSnippetLength: Int) -> [ContextSnippet] {
        [
            .init(source: "Sources/App/Sidebar.swift:12", content: "collapsed.toggle()"),
            .init(source: "Sources/App/Layout.swift:44", content: "withAnimation(.spring())")
        ]
    }
}

private struct DupRipgrepProvider: RipgrepContextProviding {
    func search(projectRoot: URL, terms: [String], maxMatches: Int, maxSnippetLength: Int) -> [ContextSnippet] {
        [
            .init(source: "Sources/App/Sidebar.swift:12", content: "collapsed.toggle()"),
            .init(source: "Sources/App/Sidebar.swift:12", content: "collapsed.toggle()"),
            .init(source: "Sources/App/Sidebar.swift:20", content: "if collapsed {"),
            .init(source: "Sources/App/Sidebar.swift:20", content: "if collapsed {")
        ]
    }
}
