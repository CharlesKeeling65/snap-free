import Foundation

public struct PromptContextSnippet: Equatable {
    public let source: String
    public let content: String

    public init(source: String, content: String) {
        self.source = source
        self.content = content
    }
}

public struct PromptComposeRequest: Equatable {
    public let task: String
    public let targetElementNumbers: [Int]
    public let currentBehavior: String
    public let expectedBehavior: String
    public let reproSteps: [String]
    public let constraints: [String]
    public let relevantFiles: [String]
    public let contextSnippets: [PromptContextSnippet]

    public init(
        task: String,
        targetElementNumbers: [Int],
        currentBehavior: String,
        expectedBehavior: String,
        reproSteps: [String],
        constraints: [String],
        relevantFiles: [String],
        contextSnippets: [PromptContextSnippet]
    ) {
        self.task = task
        self.targetElementNumbers = targetElementNumbers
        self.currentBehavior = currentBehavior
        self.expectedBehavior = expectedBehavior
        self.reproSteps = reproSteps
        self.constraints = constraints
        self.relevantFiles = relevantFiles
        self.contextSnippets = contextSnippets
    }
}

public struct PromptComposer {
    public init() {}

    public func compose(request: PromptComposeRequest) -> String {
        composeDraft(request: request).markdown
    }

    public func composeDraft(request: PromptComposeRequest) -> PromptDraft {
        let targets = request.targetElementNumbers.map { "#\($0)" }.joined(separator: ", ")
        let repro = renderList(request.reproSteps)
        let constraints = renderList(request.constraints)
        let files = renderList(request.relevantFiles)
        let snippets = request.contextSnippets.isEmpty
            ? "- (none)"
            : request.contextSnippets.map { "- `\($0.source)`\n  \($0.content)" }.joined(separator: "\n")

        let markdown = """
        ## Task
        \(request.task)

        ## Target UI element(s)
        \(targets.isEmpty ? "(none)" : targets)

        ## Current behavior
        \(request.currentBehavior)

        ## Expected behavior / Acceptance criteria
        \(request.expectedBehavior)

        ## Repro steps
        \(repro)

        ## Constraints
        \(constraints)

        ## Relevant files
        \(files)

        ## Context snippets
        \(snippets)
        """

        let payload = PromptPayload(
            task: request.task,
            targetUIElements: request.targetElementNumbers.map { "#\($0)" },
            currentBehavior: request.currentBehavior,
            expectedBehavior: request.expectedBehavior,
            reproSteps: request.reproSteps,
            constraints: request.constraints,
            relevantFiles: request.relevantFiles,
            contextSnippets: request.contextSnippets.map {
                PromptPayload.Snippet(source: $0.source, content: $0.content)
            }
        )

        let json = (try? JSONEncoder.prompt.encode(payload)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return PromptDraft(markdown: markdown, json: json)
    }

    private func renderList(_ values: [String]) -> String {
        values.isEmpty ? "- (none)" : values.map { "- \($0)" }.joined(separator: "\n")
    }
}

private struct PromptPayload: Encodable {
    struct Snippet: Encodable {
        let source: String
        let content: String
    }

    let task: String
    let targetUIElements: [String]
    let currentBehavior: String
    let expectedBehavior: String
    let reproSteps: [String]
    let constraints: [String]
    let relevantFiles: [String]
    let contextSnippets: [Snippet]
}

private extension JSONEncoder {
    static var prompt: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
