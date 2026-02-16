import Foundation

public protocol RipgrepContextProviding {
    func search(projectRoot: URL, terms: [String], maxMatches: Int, maxSnippetLength: Int) -> [ContextSnippet]
}

public struct RipgrepContextProvider: RipgrepContextProviding {
    private let runner: CommandRunning

    public init(runner: CommandRunning = ProcessCommandRunner()) {
        self.runner = runner
    }

    public func search(projectRoot: URL, terms: [String], maxMatches: Int, maxSnippetLength: Int) -> [ContextSnippet] {
        var snippets: [ContextSnippet] = []
        var seen = Set<String>()

        for term in terms where !term.isEmpty {
            guard snippets.count < maxMatches else { break }

            let result = try? runner.run(
                command: "rg",
                arguments: ["-n", "--no-heading", "--color", "never", "-S", "--max-count", "2", term, "."],
                currentDirectory: projectRoot
            )

            guard let result, result.status == 0 || result.status == 1 else { continue }

            for line in result.stdout.split(separator: "\n") {
                guard snippets.count < maxMatches else { break }
                guard let snippet = parseRipgrepLine(String(line), maxSnippetLength: maxSnippetLength) else { continue }
                let key = "\(snippet.source)|\(snippet.content)"
                if seen.insert(key).inserted {
                    snippets.append(snippet)
                }
            }
        }

        return snippets
    }

    private func parseRipgrepLine(_ line: String, maxSnippetLength: Int) -> ContextSnippet? {
        // Format: file:line:content
        let parts = line.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }

        let file = String(parts[0])
        let lineNo = String(parts[1])
        var content = String(parts[2]).trimmingCharacters(in: .whitespacesAndNewlines)
        if content.count > maxSnippetLength {
            let end = content.index(content.startIndex, offsetBy: maxSnippetLength)
            content = String(content[..<end])
        }

        return ContextSnippet(source: "\(file):\(lineNo)", content: content)
    }
}
