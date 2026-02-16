import AppKit

@MainActor
protocol RegionSelecting {
    func selectRegion() async -> CGRect?
}

@MainActor
final class RegionSelectionOverlayController: NSObject, RegionSelecting {
    private var window: RegionSelectionWindow?
    private var continuation: CheckedContinuation<CGRect?, Never>?

    func selectRegion() async -> CGRect? {
        guard continuation == nil else { return nil }

        let targetScreen = activeScreenForCursor() ?? NSScreen.main
        guard let targetScreen else { return nil }

        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            presentOverlay(on: targetScreen)
        }
    }

    private func presentOverlay(on screen: NSScreen) {
        let window = RegionSelectionWindow(contentRect: screen.frame)
        window.delegate = self

        let selectionView = RegionSelectionView(
            frame: NSRect(origin: .zero, size: screen.frame.size),
            onComplete: { [weak self] localRect in
                guard let self else { return }
                // Convert local view coordinates into global screen coordinates.
                let globalRect = localRect.offsetBy(dx: screen.frame.minX, dy: screen.frame.minY)
                self.finish(with: globalRect)
            },
            onCancel: { [weak self] in
                self?.finish(with: nil)
            }
        )

        window.contentView = selectionView
        self.window = window

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func activeScreenForCursor() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first(where: { $0.frame.contains(mouse) })
    }

    private func finish(with rect: CGRect?) {
        continuation?.resume(returning: rect)
        continuation = nil

        window?.orderOut(nil)
        window = nil
    }
}

extension RegionSelectionOverlayController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        if continuation != nil {
            finish(with: nil)
        }
    }
}

final class RegionSelectionWindow: NSWindow {
    init(contentRect: CGRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        level = .screenSaver
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class RegionSelectionView: NSView {
    private let onComplete: (CGRect) -> Void
    private let onCancel: () -> Void

    private var startPoint: CGPoint?
    private var currentPoint: CGPoint?

    init(frame frameRect: NSRect, onComplete: @escaping (CGRect) -> Void, onCancel: @escaping () -> Void) {
        self.onComplete = onComplete
        self.onCancel = onCancel
        super.init(frame: frameRect)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.25).setFill()
        dirtyRect.fill()

        guard let selectionRect else { return }

        NSColor.clear.setFill()
        selectionRect.fill(using: .clear)

        NSColor.systemBlue.withAlphaComponent(0.9).setStroke()
        let path = NSBezierPath(rect: selectionRect)
        path.lineWidth = 2
        path.stroke()
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        startPoint = point
        currentPoint = point
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)
        needsDisplay = true

        guard let rect = selectionRect, rect.width >= 4, rect.height >= 4 else {
            onCancel()
            return
        }

        onComplete(rect)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // ESC
            onCancel()
            return
        }
        super.keyDown(with: event)
    }

    private var selectionRect: CGRect? {
        guard let startPoint, let currentPoint else { return nil }
        let x = min(startPoint.x, currentPoint.x)
        let y = min(startPoint.y, currentPoint.y)
        let width = abs(currentPoint.x - startPoint.x)
        let height = abs(currentPoint.y - startPoint.y)
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
