import AppKit
import SwiftUI

@MainActor
final class AppController: ObservableObject {
    let captureViewModel: CaptureViewModel
    private var overlayDockController: OverlayDockController?
    private var started = false

    init(captureViewModel: CaptureViewModel = .init()) {
        self.captureViewModel = captureViewModel
    }

    func start(openMainWindow: @escaping () -> Void) {
        guard !started else { return }
        started = true

        captureViewModel.start()
        overlayDockController = OverlayDockController(
            viewModel: captureViewModel,
            openMainWindow: openMainWindow,
            toggleDockVisibility: { [weak self] in self?.toggleDockVisibility() }
        )
        overlayDockController?.show()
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
    }
}
