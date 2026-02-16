import Foundation
import LLM

public struct AppOrchestrator {
    private let composer: PromptComposer

    public init(composer: PromptComposer = .init()) {
        self.composer = composer
    }

    public func buildPromptPreview(task: String, targetElementNumbers: [Int]) -> String {
        composer.compose(
            request: .init(
                task: task,
                targetElementNumbers: targetElementNumbers,
                currentBehavior: "Unknown",
                expectedBehavior: "Describe expected behavior",
                reproSteps: ["Capture screen", "Select UI element"],
                constraints: ["Keep scope minimal"],
                relevantFiles: [],
                contextSnippets: []
            )
        )
    }
}
