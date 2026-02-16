import AppKit
import SwiftUI

@MainActor
final class OverlayDockController {
    private let panel: NSPanel
    private let hostingView: NSHostingView<OverlayDockView>
    private var isVisible = false

    init(viewModel: CaptureViewModel, openMainWindow: @escaping () -> Void, toggleDockVisibility: @escaping () -> Void) {
        let contentRect = NSRect(x: 0, y: 0, width: 430, height: 60)
        panel = NSPanel(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true

        hostingView = NSHostingView(
            rootView: OverlayDockView(
                viewModel: viewModel,
                openMainWindow: openMainWindow,
                toggleDockVisibility: toggleDockVisibility
            )
        )
        hostingView.frame = contentRect
        panel.contentView = hostingView

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(reposition),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func show() {
        guard !isVisible else { return }
        reposition()
        panel.orderFrontRegardless()
        isVisible = true
    }

    func hide() {
        guard isVisible else { return }
        panel.orderOut(nil)
        isVisible = false
    }

    func toggle() {
        isVisible ? hide() : show()
    }

    @objc
    private func reposition() {
        guard let screen = NSScreen.main else { return }
        let visibleFrame = screen.visibleFrame
        let targetX = visibleFrame.midX - panel.frame.width / 2
        let targetY = visibleFrame.minY + 24
        panel.setFrameOrigin(NSPoint(x: targetX, y: targetY))
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
