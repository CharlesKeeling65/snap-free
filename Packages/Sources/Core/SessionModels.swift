import Foundation

public struct Session: Identifiable, Equatable, Codable {
    public let id: UUID
    public let createdAt: Date
    public let appBundleID: String?
    public let windowTitle: String?
    public let projectRoot: URL?
    public let capture: CaptureArtifact
    public let uiIndex: UIIndexArtifact
    public let context: ContextArtifact
    public let prompt: PromptArtifact
    public let outputs: [OutputArtifact]

    public init(
        id: UUID,
        createdAt: Date,
        appBundleID: String?,
        windowTitle: String?,
        projectRoot: URL?,
        capture: CaptureArtifact,
        uiIndex: UIIndexArtifact,
        context: ContextArtifact,
        prompt: PromptArtifact,
        outputs: [OutputArtifact]
    ) {
        self.id = id
        self.createdAt = createdAt
        self.appBundleID = appBundleID
        self.windowTitle = windowTitle
        self.projectRoot = projectRoot
        self.capture = capture
        self.uiIndex = uiIndex
        self.context = context
        self.prompt = prompt
        self.outputs = outputs
    }
}

public struct CaptureArtifact: Equatable, Codable {
    public let rawImagePath: String
    public let annotatedImagePath: String
    public let metadataPath: String

    public init(rawImagePath: String, annotatedImagePath: String, metadataPath: String) {
        self.rawImagePath = rawImagePath
        self.annotatedImagePath = annotatedImagePath
        self.metadataPath = metadataPath
    }
}

public enum UIElementSource: String, Equatable, Codable {
    case ax
    case vision
    case ocr
}

public struct UIIndexArtifact: Equatable, Codable {
    public let elementsPath: String
    public let sourceSummary: [UIElementSource]

    public init(elementsPath: String, sourceSummary: [UIElementSource]) {
        self.elementsPath = elementsPath
        self.sourceSummary = sourceSummary
    }
}

public struct ContextArtifact: Equatable, Codable {
    public let chunksPath: String
    public let totalChunks: Int

    public init(chunksPath: String, totalChunks: Int) {
        self.chunksPath = chunksPath
        self.totalChunks = totalChunks
    }
}

public struct PromptArtifact: Equatable, Codable {
    public let markdownPath: String
    public let jsonPath: String

    public init(markdownPath: String, jsonPath: String) {
        self.markdownPath = markdownPath
        self.jsonPath = jsonPath
    }
}

public struct OutputArtifact: Equatable, Codable {
    public let channel: OutputChannel
    public let payloadPath: String

    public init(channel: OutputChannel, payloadPath: String) {
        self.channel = channel
        self.payloadPath = payloadPath
    }
}

public enum OutputChannel: String, Equatable, Codable {
    case clipboard
    case fileExport
    case cursorBridge
    case vscodeBridge
}
