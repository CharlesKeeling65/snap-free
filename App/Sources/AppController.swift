import AppKit
import Core
import Integrations
import SwiftUI

@MainActor
final class AppController: ObservableObject {
    let captureViewModel: CaptureViewModel
    @Published private(set) var bridgeStatusText: String = "Bridge: starting"
    @Published private(set) var bridgeEndpointText: String = ""
    @Published private(set) var bridgeTokenPreview: String = ""
    @Published var cleanupSessionDays: Int
    @Published var cleanupExportDays: Int
    @Published var cleanupMaxSizeGB: Int

    private var overlayDockController: OverlayDockController?
    private let bridgeTokenStore: BridgeTokenStoring
    private let bridgeServer: LocalBridgeServer
    private let bridgeClient: LocalBridgeClient
    private let redactionEngine: RedactionEngine
    private let cleanupService: ArtifactCleanupService
    private let cleanupPolicyStore: CleanupPolicyStoring
    private var started = false

    init(captureViewModel: CaptureViewModel? = nil) {
        let store = (try? FileBridgeTokenStore()) ?? InMemoryBridgeTokenStore(initialToken: "dev-token")
        self.bridgeTokenStore = store
        self.bridgeServer = LocalBridgeServer(tokenStore: store)
        self.bridgeClient = LocalBridgeClient(baseURL: URL(string: "http://127.0.0.1:8765")!, tokenStore: store)
        self.redactionEngine = .init()
        self.cleanupService = .init()
        self.cleanupPolicyStore = UserDefaultsCleanupPolicyStore()

        let initialPolicy = self.cleanupPolicyStore.load()
        self.cleanupSessionDays = initialPolicy.sessionMaxAgeDays
        self.cleanupExportDays = initialPolicy.exportMaxAgeDays
        self.cleanupMaxSizeGB = max(1, Int(initialPolicy.maxTotalBytes / (1024 * 1024 * 1024)))

        if let captureViewModel {
            self.captureViewModel = captureViewModel
        } else {
            let writer = SessionArtifactWriter(
                cleanupPolicyProvider: { [weak self] in
                    self?.cleanupPolicyStore.load() ?? initialPolicy
                }
            )
            self.captureViewModel = CaptureViewModel(sessionWriter: writer)
        }
    }

    func saveCleanupPolicy() {
        let policy = ArtifactCleanupPolicy(
            sessionMaxAgeDays: max(cleanupSessionDays, 1),
            exportMaxAgeDays: max(cleanupExportDays, 1),
            maxTotalBytes: Int64(max(cleanupMaxSizeGB, 1)) * 1024 * 1024 * 1024
        )
        cleanupPolicyStore.save(policy)
        bridgeStatusText = "Cleanup policy saved"
    }

    func start(openMainWindow: @escaping () -> Void) {
        guard !started else { return }
        started = true

        captureViewModel.start()
        overlayDockController = OverlayDockController(
            viewModel: captureViewModel,
            sendToIDE: { [weak self] in self?.sendSelectedSessionToIDE() },
            openMainWindow: openMainWindow,
            toggleDockVisibility: { [weak self] in self?.toggleDockVisibility() }
        )
        overlayDockController?.show()

        startBridgeIfNeeded()
    }

    func toggleDockVisibility() {
        overlayDockController?.toggle()
    }

    func captureNow() {
        Task { await captureViewModel.captureFromHotkey() }
    }

    func captureRegion() {
        Task { await captureViewModel.captureSelectedRegion() }
    }

    func stop() {
        captureViewModel.stop()
        overlayDockController?.hide()
        bridgeServer.stop()
    }

    func sendSelectedSessionToIDE() {
        guard let session = captureViewModel.selectedSession else {
            bridgeStatusText = "Bridge: no session selected"
            return
        }

        let promptPath = session.prompt.markdownPath
        guard let prompt = try? String(contentsOfFile: promptPath, encoding: .utf8), !prompt.isEmpty else {
            bridgeStatusText = "Bridge: prompt unavailable"
            return
        }
        let redacted = redactionEngine.redact(text: prompt, sourcePath: promptPath)

        let payload = BridgePromptPayload(
            sessionID: session.id.uuidString,
            prompt: redacted.text,
            createdAt: Date()
        )

        Task {
            do {
                try await bridgeClient.sendPrompt(payload)
                await MainActor.run {
                    let suffix = redacted.findings.isEmpty ? "" : " (\(redacted.findings.count) redaction(s))"
                    bridgeStatusText = "Bridge: sent session \(session.id.uuidString.prefix(8))\(suffix)"
                }
            } catch {
                await MainActor.run {
                    bridgeStatusText = "Bridge send failed: \(error.localizedDescription)"
                }
            }
        }
    }

    func exportSelectedSessionPackage() {
        guard let result = captureViewModel.exportSelectedSessionPackage() else {
            return
        }
        bridgeStatusText = "Exported: \(result.exportRootPath)"
    }

    func runCleanupNow() {
        do {
            guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
                bridgeStatusText = "Cleanup failed: app support unavailable"
                return
            }
            let root = appSupport.appendingPathComponent("snap-free", isDirectory: true)
            let report = try cleanupService.cleanup(root: root, policy: cleanupPolicyStore.load())
            bridgeStatusText = "Cleanup: deleted \(report.deletedItemCount), reclaimed \(report.deletedBytes) bytes"
        } catch {
            bridgeStatusText = "Cleanup failed: \(error.localizedDescription)"
        }
    }

    func rotateBridgeToken() {
        do {
            _ = try bridgeTokenStore.rotateToken()
            bridgeStatusText = "Bridge: token rotated (restart required)"
            updateBridgeInfo()
        } catch {
            bridgeStatusText = "Bridge: rotate token failed"
        }
    }

    private func startBridgeIfNeeded() {
        do {
            try bridgeServer.start()
            bridgeStatusText = "Bridge: running"
            updateBridgeInfo()
        } catch {
            bridgeStatusText = "Bridge: failed to start"
        }
    }

    private func updateBridgeInfo() {
        bridgeEndpointText = bridgeServer.endpoint.absoluteString
        if let token = try? bridgeTokenStore.loadToken() {
            bridgeTokenPreview = String(token.prefix(8)) + "..."
        } else {
            bridgeTokenPreview = "-"
        }
    }
}
