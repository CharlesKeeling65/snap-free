import AppKit
import SwiftUI

@MainActor
final class OverlayDockController: NSObject, NSWindowDelegate {
    private let panel: OverlayDockPanel
    private let hostingView: NSHostingView<OverlayDockView>
    private let positionStore: OverlayDockPositionStore
    private var isVisible = false
    private var suppressPositionPersist = false

    init(
        viewModel: CaptureViewModel,
        sendToIDE: @escaping () -> Void,
        openMainWindow: @escaping () -> Void,
        toggleDockVisibility: @escaping () -> Void,
        positionStore: OverlayDockPositionStore = .init()
    ) {
        self.positionStore = positionStore

        let contentRect = NSRect(x: 0, y: 0, width: 430, height: 60)
        panel = OverlayDockPanel(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        // Keep panel interactive without stealing main-app focus.
        panel.level = .statusBar
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isMovableByWindowBackground = true
        panel.worksWhenModal = true

        // Behavior tuning for Spaces/full-screen and window cycling.
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.animationBehavior = .utilityWindow

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false

        hostingView = NSHostingView(
            rootView: OverlayDockView(
                viewModel: viewModel,
                sendToIDE: sendToIDE,
                openMainWindow: openMainWindow,
                toggleDockVisibility: toggleDockVisibility
            )
        )
        hostingView.frame = contentRect
        panel.contentView = hostingView

        super.init()
        panel.delegate = self

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenParameterChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func show() {
        guard !isVisible else { return }
        placeInitialPosition()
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

    func windowDidMove(_ notification: Notification) {
        guard !suppressPositionPersist else { return }
        positionStore.save(origin: panel.frame.origin)
    }

    @objc
    private func handleScreenParameterChange() {
        guard isVisible else { return }
        clampIntoNearestVisibleScreen()
    }

    private func placeInitialPosition() {
        if let savedOrigin = positionStore.loadOrigin() {
            setPanelOrigin(clamp(savedOrigin, using: preferredScreen(for: savedOrigin) ?? targetScreen()))
            return
        }

        // Default anchor: bottom-center of the target screen.
        let screen = targetScreen()
        let visibleFrame = screen.visibleFrame
        let origin = CGPoint(
            x: visibleFrame.midX - panel.frame.width / 2,
            y: visibleFrame.minY + 24
        )
        setPanelOrigin(origin)
    }

    private func clampIntoNearestVisibleScreen() {
        let current = panel.frame.origin
        let screen = preferredScreen(for: current) ?? targetScreen()
        setPanelOrigin(clamp(current, using: screen))
    }

    private func targetScreen() -> NSScreen {
        let mouseLocation = NSEvent.mouseLocation
        return preferredScreen(for: mouseLocation) ?? NSScreen.main ?? NSScreen.screens.first!
    }

    private func preferredScreen(for point: CGPoint) -> NSScreen? {
        NSScreen.screens.first(where: { $0.frame.contains(point) })
    }

    private func clamp(_ origin: CGPoint, using screen: NSScreen) -> CGPoint {
        let visible = screen.visibleFrame
        let minX = visible.minX
        let maxX = visible.maxX - panel.frame.width
        let minY = visible.minY
        let maxY = visible.maxY - panel.frame.height

        return CGPoint(
            x: min(max(origin.x, minX), maxX),
            y: min(max(origin.y, minY), maxY)
        )
    }

    private func setPanelOrigin(_ origin: CGPoint) {
        suppressPositionPersist = true
        panel.setFrameOrigin(origin)
        suppressPositionPersist = false
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
