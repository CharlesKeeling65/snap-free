import XCTest
@testable import LLM

final class PromptComposerTests: XCTestCase {
    func test_promptComposerBuildsStructuredPrompt() {
        let draft = PromptComposer().composeDraft(
            request: PromptComposeRequest(
                task: "Fix sidebar collapse behavior",
                targetElementNumbers: [12],
                currentBehavior: "Sidebar jumps after click",
                expectedBehavior: "Sidebar animates smoothly",
                reproSteps: ["Open settings", "Click collapse icon"],
                constraints: ["Do not change backend API"],
                relevantFiles: ["apps/web/src/sidebar.tsx"],
                contextSnippets: [
                    PromptContextSnippet(
                        source: "apps/web/src/sidebar.tsx:20",
                        content: "setCollapsed(!collapsed)"
                    )
                ]
            )
        )

        XCTAssertTrue(draft.markdown.contains("## Task"))
        XCTAssertTrue(draft.markdown.contains("#12"))
        XCTAssertTrue(draft.markdown.contains("## Expected behavior / Acceptance criteria"))
        XCTAssertTrue(draft.markdown.contains("apps/web/src/sidebar.tsx"))
        XCTAssertTrue(draft.json.contains("\"task\""))
        XCTAssertTrue(draft.json.contains("\"contextSnippets\""))
    }

    func test_promptComposerFallsBackToNoneWhenSectionsEmpty() {
        let draft = PromptComposer().composeDraft(
            request: PromptComposeRequest(
                task: "Do it",
                targetElementNumbers: [],
                currentBehavior: "n/a",
                expectedBehavior: "n/a",
                reproSteps: [],
                constraints: [],
                relevantFiles: [],
                contextSnippets: []
            )
        )

        XCTAssertTrue(draft.markdown.contains("## Relevant files"))
        XCTAssertTrue(draft.markdown.contains("- (none)"))
        XCTAssertTrue(draft.markdown.contains("## Context snippets"))
        XCTAssertTrue(draft.markdown.contains("(none)"))
    }
}
