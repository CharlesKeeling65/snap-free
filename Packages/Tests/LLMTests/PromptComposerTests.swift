import XCTest
@testable import LLM

final class PromptComposerTests: XCTestCase {
    func test_promptComposerBuildsStructuredPrompt() {
        let prompt = PromptComposer().compose(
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

        XCTAssertTrue(prompt.contains("## Task"))
        XCTAssertTrue(prompt.contains("#12"))
        XCTAssertTrue(prompt.contains("## Expected behavior / Acceptance criteria"))
        XCTAssertTrue(prompt.contains("apps/web/src/sidebar.tsx"))
    }
}
