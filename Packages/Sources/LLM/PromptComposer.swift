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
        let targets = request.targetElementNumbers.map { "#\($0)" }.joined(separator: ", ")
        let repro = request.reproSteps.map { "- \($0)" }.joined(separator: "\n")
        let constraints = request.constraints.map { "- \($0)" }.joined(separator: "\n")
        let files = request.relevantFiles.map { "- \($0)" }.joined(separator: "\n")
        let snippets = request.contextSnippets.map { "- `\($0.source)`\n  \($0.content)" }.joined(separator: "\n")

        return """
        ## Task
        \(request.task)

        ## Target UI element(s)
        \(targets)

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
    }
}
