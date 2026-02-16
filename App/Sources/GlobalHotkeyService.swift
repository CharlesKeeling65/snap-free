import AppKit

protocol HotkeyListening: AnyObject {
    func start(handler: @escaping () -> Void)
    func stop()
}

final class GlobalHotkeyService: HotkeyListening {
    private var globalMonitor: Any?
    private var localMonitor: Any?

    func start(handler: @escaping () -> Void) {
        stop()

        let callback: (NSEvent) -> Void = { event in
            guard event.type == .keyDown else { return }
            guard event.keyCode == 19 else { return } // '2' key
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            guard flags.contains([.command, .shift]) else { return }
            handler()
        }

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown, handler: callback)
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            callback(event)
            return event
        }
    }

    func stop() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
    }

    deinit {
        stop()
    }
}
