import Foundation

public struct ContextRetrievalQuery: Equatable {
    public let projectRoot: URL
    public let intent: String
    public let uiTerms: [String]
    public let maxChunks: Int
    public let maxSnippetLength: Int

    public init(
        projectRoot: URL,
        intent: String,
        uiTerms: [String] = [],
        maxChunks: Int = 8,
        maxSnippetLength: Int = 280
    ) {
        self.projectRoot = projectRoot
        self.intent = intent
        self.uiTerms = uiTerms
        self.maxChunks = maxChunks
        self.maxSnippetLength = maxSnippetLength
    }
}

public struct ContextSnippet: Equatable {
    public let source: String
    public let content: String

    public init(source: String, content: String) {
        self.source = source
        self.content = content
    }
}

public struct RetrievedContext: Equatable {
    public let branch: String?
    public let gitDiff: String?
    public let relevantFiles: [String]
    public let snippets: [ContextSnippet]

    public init(branch: String?, gitDiff: String?, relevantFiles: [String], snippets: [ContextSnippet]) {
        self.branch = branch
        self.gitDiff = gitDiff
        self.relevantFiles = relevantFiles
        self.snippets = snippets
    }
}
