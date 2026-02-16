import Foundation

public struct PromptDraft: Equatable {
    public let markdown: String
    public let json: String

    public init(markdown: String, json: String) {
        self.markdown = markdown
        self.json = json
    }
}
