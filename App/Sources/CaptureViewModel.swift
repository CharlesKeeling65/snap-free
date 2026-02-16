import AppKit
import Core
import Foundation
import Persistence
import SnapSystem
import SnapVision

@MainActor
final class CaptureViewModel: ObservableObject {
    @Published var statusText: String = "Ready"
    @Published var permissionText: String = "Not checked"
    @Published var previewImage: NSImage?
    @Published var indexedElements: [IndexedElement] = []
    @Published var permissionSnapshot: PermissionSnapshot = .init(screenRecording: .unknown, accessibility: .unknown)
    @Published var lastSessionPath: String?
    @Published var lastExportPath: String?
    @Published var sessions: [Session] = []
    @Published var selectedSessionID: UUID?
    var selectedSession: Session? {
        sessions.first(where: { $0.id == selectedSessionID })
    }

    private let permissionChecker: PermissionChecking
    private let permissionStateMachine: PermissionStateMachine
    private let hotkeyService: HotkeyListening
    private let regionSelector: RegionSelecting
    private let sessionWriter: SessionArtifactWriter
    private var started = false

    init(
        permissionChecker: PermissionChecking = SystemPermissionChecker(),
        permissionStateMachine: PermissionStateMachine = .init(),
        hotkeyService: HotkeyListening = GlobalHotkeyService(),
        regionSelector: RegionSelecting = RegionSelectionOverlayController(),
        sessionWriter: SessionArtifactWriter = .init()
    ) {
        self.permissionChecker = permissionChecker
        self.permissionStateMachine = permissionStateMachine
        self.hotkeyService = hotkeyService
        self.regionSelector = regionSelector
        self.sessionWriter = sessionWriter
    }

    func start() {
        guard !started else { return }
        started = true
        refreshPermissions()
        refreshSessions()
        hotkeyService.start { [weak self] in
            Task { @MainActor in
                await self?.captureFromHotkey()
            }
        }
    }

    func stop() {
        hotkeyService.stop()
        started = false
    }

    func refreshPermissions() {
        let snapshot = permissionChecker.currentSnapshot()
        permissionSnapshot = snapshot
        permissionText = "Screen: \(snapshot.screenRecording.rawValue), AX: \(snapshot.accessibility.rawValue)"
    }

    func refreshSessions(
        appBundleID: String? = nil,
        projectRootPathPrefix: String? = nil
    ) {
        do {
            let listed = try sessionWriter.listSessions(
                query: .init(
                    appBundleID: appBundleID,
                    projectRootPathPrefix: projectRootPathPrefix,
                    limit: 100
                )
            )
            sessions = listed
            if selectedSessionID == nil {
                selectedSessionID = listed.first?.id
            }
        } catch {
            statusText = "Load sessions failed: \(error.localizedDescription)"
        }
    }

    func selectSession(id: UUID) {
        guard let session = sessions.first(where: { $0.id == id }) else { return }
        selectedSessionID = id
        lastSessionPath = URL(fileURLWithPath: session.capture.rawImagePath).deletingLastPathComponent().path
        if let image = NSImage(contentsOfFile: session.capture.annotatedImagePath) {
            previewImage = image
        }
    }

    func exportSelectedSessionPackage() -> SessionExportResult? {
        guard let session = selectedSession else {
            statusText = "Export failed: no session selected"
            return nil
        }

        do {
            let result = try sessionWriter.export(session: session)
            lastExportPath = result.exportRootPath
            statusText = "Exported snap_session package (\(result.redactionFindingCount) redaction(s))"
            return result
        } catch {
            statusText = "Export failed: \(error.localizedDescription)"
            return nil
        }
    }

    func captureFromHotkey() async {
        await capture(mode: .frontmostWindow)
    }

    func captureSelectedRegion() async {
        guard let region = await regionSelector.selectRegion() else {
            statusText = "Region selection canceled"
            return
        }
        await capture(mode: .region(region))
    }

    private func capture(mode: CaptureMode) async {
        let snapshot = permissionChecker.currentSnapshot()
        permissionSnapshot = snapshot
        permissionText = "Screen: \(snapshot.screenRecording.rawValue), AX: \(snapshot.accessibility.rawValue)"

        let resolution = permissionStateMachine.resolve(snapshot)
        switch resolution.mode {
        case .blocked(let reason):
            statusText = "Blocked: \(reason)"
            return
        case .hybrid:
            statusText = "Hotkey triggered: running hybrid pipeline"
            await runPipeline(axIndexer: AXIndexer(), mode: mode)
        case .visionOnly(let reason):
            statusText = "Hotkey triggered: \(reason)"
            await runPipeline(axIndexer: StubAXIndexer(), mode: mode)
        }
    }

    func openScreenRecordingSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func runPipeline(axIndexer: AXIndexing, mode: CaptureMode) async {
        do {
            let detector = makeVisionDetector()
            let pipeline = SmartScreenshotPipeline(
                captureService: CGScreenCaptureService(),
                axIndexer: axIndexer,
                visionDetector: detector,
                ocrRecognizer: PlatformVisionOCRRecognizer(),
                fusionEngine: FusionEngine(iouThreshold: 0.4)
            )

            let result = try await pipeline.run(mode: mode)
            indexedElements = result.elements
            let annotated = CapturePreviewRenderer.render(image: result.capture.image, elements: result.elements)
            previewImage = annotated

            let session = try sessionWriter.persist(
                capture: result.capture,
                annotatedPreview: annotated,
                elements: result.elements,
                statusText: statusText
            )

            lastSessionPath = URL(fileURLWithPath: session.capture.rawImagePath).deletingLastPathComponent().path
            statusText = "Captured \(result.elements.count) element(s), session saved"
            refreshSessions()
            selectedSessionID = session.id
        } catch {
            statusText = "Capture failed: \(error.localizedDescription)"
        }
    }

    private func makeVisionDetector() -> any VisionDetecting {
        let env = ProcessInfo.processInfo.environment
        if let apiKey = env["GEMINI_API_KEY"], !apiKey.isEmpty {
            return GeminiVisionDetector(
                configuration: .init(
                    apiKey: apiKey,
                    model: env["GEMINI_MODEL"] ?? "gemini-2.5-flash",
                    prompt: env["GEMINI_UI_PROMPT"] ?? "Detect actionable UI elements and return structured JSON."
                )
            )
        }
        return StubVisionDetector()
    }
}
