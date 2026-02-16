import AppKit
import Foundation
import SnapSystem
import Vision

@MainActor
final class CaptureViewModel: ObservableObject {
    @Published var statusText: String = "Ready"
    @Published var permissionText: String = "Not checked"
    @Published var previewImage: NSImage?
    @Published var indexedElements: [IndexedElement] = []

    private let permissionChecker: PermissionChecking
    private let permissionStateMachine: PermissionStateMachine
    private let hotkeyService: HotkeyListening

    init(
        permissionChecker: PermissionChecking = SystemPermissionChecker(),
        permissionStateMachine: PermissionStateMachine = .init(),
        hotkeyService: HotkeyListening = GlobalHotkeyService()
    ) {
        self.permissionChecker = permissionChecker
        self.permissionStateMachine = permissionStateMachine
        self.hotkeyService = hotkeyService
    }

    func start() {
        refreshPermissions()
        hotkeyService.start { [weak self] in
            Task { @MainActor in
                await self?.captureFromHotkey()
            }
        }
    }

    func stop() {
        hotkeyService.stop()
    }

    func refreshPermissions() {
        let snapshot = permissionChecker.currentSnapshot()
        permissionText = "Screen: \(snapshot.screenRecording.rawValue), AX: \(snapshot.accessibility.rawValue)"
    }

    func captureFromHotkey() async {
        let snapshot = permissionChecker.currentSnapshot()
        permissionText = "Screen: \(snapshot.screenRecording.rawValue), AX: \(snapshot.accessibility.rawValue)"

        let resolution = permissionStateMachine.resolve(snapshot)
        switch resolution.mode {
        case .blocked(let reason):
            statusText = "Blocked: \(reason)"
            return
        case .hybrid:
            statusText = "Hotkey triggered: running hybrid pipeline"
            await runPipeline(axIndexer: AXIndexer())
        case .visionOnly(let reason):
            statusText = "Hotkey triggered: \(reason)"
            await runPipeline(axIndexer: StubAXIndexer())
        }
    }

    private func runPipeline(axIndexer: AXIndexing) async {
        do {
            let detector = makeVisionDetector()
            let pipeline = SmartScreenshotPipeline(
                captureService: CGScreenCaptureService(),
                axIndexer: axIndexer,
                visionDetector: detector,
                fusionEngine: FusionEngine(iouThreshold: 0.4)
            )

            let result = try await pipeline.run(mode: .frontmostWindow)
            indexedElements = result.elements
            previewImage = CapturePreviewRenderer.render(image: result.capture.image, elements: result.elements)
            statusText = "Captured \(result.elements.count) element(s)"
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
