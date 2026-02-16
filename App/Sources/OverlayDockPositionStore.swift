import AppKit

@MainActor
final class OverlayDockPositionStore {
    private let defaults: UserDefaults
    private let xKey = "overlayDock.origin.x"
    private let yKey = "overlayDock.origin.y"
    private let hasCustomKey = "overlayDock.hasCustomPosition"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hasCustomPosition: Bool {
        defaults.bool(forKey: hasCustomKey)
    }

    func save(origin: CGPoint) {
        defaults.set(origin.x, forKey: xKey)
        defaults.set(origin.y, forKey: yKey)
        defaults.set(true, forKey: hasCustomKey)
    }

    func loadOrigin() -> CGPoint? {
        guard hasCustomPosition else { return nil }
        return CGPoint(x: defaults.double(forKey: xKey), y: defaults.double(forKey: yKey))
    }
}
