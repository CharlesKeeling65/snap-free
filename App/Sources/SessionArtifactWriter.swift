import AppKit
import Core
import Foundation
import LLM
import Persistence
import SnapSystem
import SnapVision

@MainActor
final class SessionArtifactWriter {
    private let fileManager: FileManager
    private let sessionStore: SessionStoring
    private let promptComposer: PromptComposer

    init(
        fileManager: FileManager = .default,
        sessionStore: SessionStoring? = nil,
        promptComposer: PromptComposer = .init()
    ) {
        self.fileManager = fileManager
        self.promptComposer = promptComposer
        if let sessionStore {
            self.sessionStore = sessionStore
        } else {
            self.sessionStore = (try? FileSessionStore()) ?? FallbackInMemorySessionStore()
        }
    }

    func persist(capture: CaptureResult, annotatedPreview: NSImage, elements: [IndexedElement], statusText: String) throws -> Session {
        let sessionID = UUID()
        let root = try makeSessionDirectory(id: sessionID)

        let rawPath = root.appendingPathComponent("raw.png")
        let annotatedPath = root.appendingPathComponent("annotated.png")
        let metadataPath = root.appendingPathComponent("metadata.json")
        let elementsPath = root.appendingPathComponent("elements.json")
        let chunksPath = root.appendingPathComponent("chunks.json")
        let promptMarkdownPath = root.appendingPathComponent("optimized_prompt.md")
        let promptJsonPath = root.appendingPathComponent("prompt.json")

        if let rawData = pngData(from: capture.image) {
            try rawData.write(to: rawPath)
        }

        if let annotatedData = pngData(from: annotatedPreview) {
            try annotatedData.write(to: annotatedPath)
        }

        let metadata = CaptureMetadata(captureRect: capture.captureRect, imageScale: capture.imageScale)
        try JSONEncoder.pretty.encode(metadata).write(to: metadataPath)

        let elementRows = elements.map {
            ElementRow(
                role: $0.role.rawValue,
                frame: $0.frame,
                text: $0.text,
                source: $0.source.rawValue,
                confidence: $0.confidence
            )
        }
        try JSONEncoder.pretty.encode(elementRows).write(to: elementsPath)

        try JSONEncoder.pretty.encode([String]()).write(to: chunksPath)

        let promptDraft = promptComposer.composeDraft(
            request: .init(
                task: "Review detected UI elements and prepare implementation instructions",
                targetElementNumbers: Array(1...max(elements.count, 0)),
                currentBehavior: statusText,
                expectedBehavior: "User-selected region/window should be actionable",
                reproSteps: ["Trigger capture", "Inspect indexed elements"],
                constraints: ["Keep implementation scoped"],
                relevantFiles: [],
                contextSnippets: []
            )
        )

        try promptDraft.markdown.data(using: .utf8)?.write(to: promptMarkdownPath)
        try promptDraft.json.data(using: .utf8)?.write(to: promptJsonPath)

        let session = Session(
            id: sessionID,
            createdAt: Date(),
            appBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            windowTitle: NSWorkspace.shared.frontmostApplication?.localizedName,
            projectRoot: nil,
            capture: .init(
                rawImagePath: rawPath.path,
                annotatedImagePath: annotatedPath.path,
                metadataPath: metadataPath.path
            ),
            uiIndex: .init(
                elementsPath: elementsPath.path,
                sourceSummary: sourceSummary(from: elements)
            ),
            context: .init(chunksPath: chunksPath.path, totalChunks: 0),
            prompt: .init(markdownPath: promptMarkdownPath.path, jsonPath: promptJsonPath.path),
            outputs: []
        )

        try sessionStore.save(session)
        return session
    }

    func listSessions(query: SessionQuery = .init()) throws -> [Session] {
        try sessionStore.list(query: query)
    }

    private func makeSessionDirectory(id: UUID) throws -> URL {
        let appSupport = try appSupportDirectory()
        let sessionsRoot = appSupport.appendingPathComponent("snap-free/Sessions", isDirectory: true)
        try fileManager.createDirectory(at: sessionsRoot, withIntermediateDirectories: true)

        let sessionPath = sessionsRoot.appendingPathComponent(id.uuidString, isDirectory: true)
        try fileManager.createDirectory(at: sessionPath, withIntermediateDirectories: true)
        return sessionPath
    }

    private func appSupportDirectory() throws -> URL {
        guard let url = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw NSError(domain: "SessionArtifactWriter", code: 1)
        }
        return url
    }

    private func sourceSummary(from elements: [IndexedElement]) -> [UIElementSource] {
        var set = Set<UIElementSource>()
        for element in elements {
            switch element.source {
            case .ax:
                set.insert(.ax)
            case .vision:
                set.insert(.vision)
            case .ocr:
                set.insert(.ocr)
            case .hybrid:
                set.insert(.ax)
                set.insert(.vision)
            }
        }
        return Array(set)
    }

    private func pngData(from image: CGImage) -> Data? {
        let rep = NSBitmapImageRep(cgImage: image)
        return rep.representation(using: .png, properties: [:])
    }

    private func pngData(from image: NSImage) -> Data? {
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        return rep.representation(using: .png, properties: [:])
    }
}

private struct CaptureMetadata: Codable {
    let captureRect: CGRect
    let imageScale: CGFloat
}

private struct ElementRow: Codable {
    let role: String
    let frame: CGRect
    let text: String
    let source: String
    let confidence: Double
}

private final class FallbackInMemorySessionStore: SessionStoring {
    private var sessions: [Session] = []

    func save(_ session: Session) throws {
        sessions.removeAll(where: { $0.id == session.id })
        sessions.insert(session, at: 0)
    }

    func list() throws -> [Session] {
        sessions
    }

    func list(query: SessionQuery) throws -> [Session] {
        var filtered = sessions
        if let appBundleID = query.appBundleID, !appBundleID.isEmpty {
            filtered = filtered.filter { $0.appBundleID == appBundleID }
        }
        if let pathPrefix = query.projectRootPathPrefix, !pathPrefix.isEmpty {
            filtered = filtered.filter { ($0.projectRoot?.path ?? "").hasPrefix(pathPrefix) }
        }
        filtered.sort(by: { $0.createdAt > $1.createdAt })
        if let limit = query.limit, limit >= 0 {
            return Array(filtered.prefix(limit))
        }
        return filtered
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
