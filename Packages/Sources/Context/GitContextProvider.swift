import Foundation

public struct GitContext {
    public let branch: String?
    public let diff: String?

    public init(branch: String?, diff: String?) {
        self.branch = branch
        self.diff = diff
    }
}

public protocol GitContextProviding {
    func collect(projectRoot: URL) -> GitContext
}

public struct GitContextProvider: GitContextProviding {
    private let runner: CommandRunning

    public init(runner: CommandRunning = ProcessCommandRunner()) {
        self.runner = runner
    }

    public func collect(projectRoot: URL) -> GitContext {
        let branchResult = try? runner.run(
            command: "git",
            arguments: ["branch", "--show-current"],
            currentDirectory: projectRoot
        )
        let diffResult = try? runner.run(
            command: "git",
            arguments: ["diff", "--", "."],
            currentDirectory: projectRoot
        )

        let branch = branchResult?.status == 0 ? branchResult?.stdout.trimmedOrNil : nil
        let diff = diffResult?.status == 0 ? diffResult?.stdout.trimmedOrNil : nil
        return GitContext(branch: branch, diff: diff)
    }
}

private extension String {
    var trimmedOrNil: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
