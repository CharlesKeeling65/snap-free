import Foundation

public struct RedactionFinding: Equatable, Codable {
    public let type: String
    public let reason: String

    public init(type: String, reason: String) {
        self.type = type
        self.reason = reason
    }
}

public struct RedactionResult: Equatable {
    public let text: String
    public let findings: [RedactionFinding]

    public var hasRedactions: Bool {
        !findings.isEmpty
    }

    public init(text: String, findings: [RedactionFinding]) {
        self.text = text
        self.findings = findings
    }
}

public struct RedactionEngine {
    public init() {}

    public func redact(text: String, sourcePath: String? = nil) -> RedactionResult {
        var output = text
        var findings: [RedactionFinding] = []

        output = redactPrivateKeyBlocks(in: output, findings: &findings)
        output = redactBearerTokens(in: output, findings: &findings)
        output = redactGenericAssignments(in: output, findings: &findings)

        if let sourcePath, isDotEnv(path: sourcePath) {
            output = redactDotEnvLines(in: output, findings: &findings)
        }

        return RedactionResult(text: output, findings: findings)
    }

    private func redactPrivateKeyBlocks(in text: String, findings: inout [RedactionFinding]) -> String {
        replaceAll(
            pattern: "-----BEGIN [A-Z ]*PRIVATE KEY-----[\\s\\S]*?-----END [A-Z ]*PRIVATE KEY-----",
            in: text,
            with: "[REDACTED:PRIVATE_KEY]",
            findingType: "private_key",
            reason: "Detected private key block",
            options: [.dotMatchesLineSeparators]
        ) { findings.append($0) }
    }

    private func redactBearerTokens(in text: String, findings: inout [RedactionFinding]) -> String {
        replaceAll(
            pattern: "(?i)bearer\\s+[A-Za-z0-9_\\-\\.\\+\\/=]{12,}",
            in: text,
            with: "Bearer [REDACTED:TOKEN]",
            findingType: "bearer_token",
            reason: "Detected bearer token"
        ) { findings.append($0) }
    }

    private func redactGenericAssignments(in text: String, findings: inout [RedactionFinding]) -> String {
        // Redact explicit key/token/secret/password assignments in common config formats.
        replaceAll(
            pattern: "(?im)(api[_-]?key|token|secret|password)\\s*[:=]\\s*[\"']?[^\\s\"']+[\"']?",
            in: text,
            with: "$1=[REDACTED:SECRET]",
            findingType: "secret_assignment",
            reason: "Detected secret assignment"
        ) { findings.append($0) }
    }

    private func redactDotEnvLines(in text: String, findings: inout [RedactionFinding]) -> String {
        replaceAll(
            pattern: "(?im)^\\s*([A-Z0-9_]*(KEY|TOKEN|SECRET|PASSWORD)[A-Z0-9_]*)\\s*=\\s*.*$",
            in: text,
            with: "$1=[REDACTED:ENV]",
            findingType: "dotenv_secret",
            reason: "Detected sensitive dotenv variable"
        ) { findings.append($0) }
    }

    private func isDotEnv(path: String) -> Bool {
        URL(fileURLWithPath: path).lastPathComponent.lowercased() == ".env"
    }

    private func replaceAll(
        pattern: String,
        in text: String,
        with template: String,
        findingType: String,
        reason: String,
        options: NSRegularExpression.Options = [],
        onFinding: (RedactionFinding) -> Void
    ) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else {
            return text
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, options: [], range: range)
        if matches.isEmpty {
            return text
        }

        for _ in matches {
            onFinding(.init(type: findingType, reason: reason))
        }

        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: template)
    }
}
