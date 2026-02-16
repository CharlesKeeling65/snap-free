import Foundation

public protocol ContextRetrieving {
    func retrieve(query: ContextRetrievalQuery) -> RetrievedContext
}

public struct ContextRetriever: ContextRetrieving {
    private let gitProvider: GitContextProviding
    private let ripgrepProvider: RipgrepContextProviding

    public init(
        gitProvider: GitContextProviding,
        ripgrepProvider: RipgrepContextProviding
    ) {
        self.gitProvider = gitProvider
        self.ripgrepProvider = ripgrepProvider
    }

    public init(runner: CommandRunning = ProcessCommandRunner()) {
        self.gitProvider = GitContextProvider(runner: runner)
        self.ripgrepProvider = RipgrepContextProvider(runner: runner)
    }

    public func retrieve(query: ContextRetrievalQuery) -> RetrievedContext {
        let git = gitProvider.collect(projectRoot: query.projectRoot)
        let terms = searchTerms(from: query.intent, uiTerms: query.uiTerms)

        var snippets = ripgrepProvider.search(
            projectRoot: query.projectRoot,
            terms: terms,
            maxMatches: query.maxChunks,
            maxSnippetLength: query.maxSnippetLength
        )

        if let diff = git.diff, !diff.isEmpty {
            snippets.insert(
                .init(source: "git diff", content: truncate(diff, maxLength: query.maxSnippetLength)),
                at: 0
            )
        }

        let deduped = dedupe(snippets).prefix(max(query.maxChunks, 0))
        let relevantFiles = Array(Set(deduped.map { source in
            String(source.source.split(separator: ":").first ?? "")
        })).sorted()

        return RetrievedContext(
            branch: git.branch,
            gitDiff: git.diff,
            relevantFiles: relevantFiles,
            snippets: Array(deduped)
        )
    }

    private func searchTerms(from intent: String, uiTerms: [String]) -> [String] {
        let intentTerms = intent
            .lowercased()
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
            .filter { $0.count >= 3 }

        var unique = Set<String>()
        var ordered: [String] = []

        for term in intentTerms + uiTerms.map({ $0.lowercased() }) {
            guard !term.isEmpty, unique.insert(term).inserted else { continue }
            ordered.append(term)
        }

        return ordered
    }

    private func dedupe(_ snippets: [ContextSnippet]) -> [ContextSnippet] {
        var seen = Set<String>()
        var out: [ContextSnippet] = []
        for snippet in snippets {
            let key = "\(snippet.source)|\(snippet.content)"
            if seen.insert(key).inserted {
                out.append(snippet)
            }
        }
        return out
    }

    private func truncate(_ text: String, maxLength: Int) -> String {
        guard text.count > maxLength else { return text }
        let end = text.index(text.startIndex, offsetBy: maxLength)
        return String(text[..<end])
    }
}
