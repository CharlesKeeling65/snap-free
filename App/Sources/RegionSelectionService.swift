import AppKit
import SnapSystem

@MainActor
final class RegionSelectionService {
    private let selector: RegionSelecting
    private let captureService: ScreenCapturing

    init(selector: RegionSelecting = RegionSelectionOverlayController(), captureService: ScreenCapturing = CGScreenCaptureService()) {
        self.selector = selector
        self.captureService = captureService
    }

    func selectRegionAndCapture() async throws -> CaptureResult? {
        guard let rect = await selector.selectRegion() else {
            return nil
        }
        return try captureService.capture(.region(rect))
    }
}
