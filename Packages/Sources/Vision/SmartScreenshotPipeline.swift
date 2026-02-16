import SnapSystem
import CoreGraphics

public struct SmartScreenshotResult {
    public let capture: CaptureResult
    public let elements: [IndexedElement]

    public init(capture: CaptureResult, elements: [IndexedElement]) {
        self.capture = capture
        self.elements = elements
    }
}

public struct SmartScreenshotPipeline {
    private let captureService: ScreenCapturing
    private let axIndexer: AXIndexing
    private let visionDetector: VisionDetecting
    private let fusionEngine: FusionEngine

    public init(
        captureService: ScreenCapturing,
        axIndexer: AXIndexing,
        visionDetector: VisionDetecting,
        fusionEngine: FusionEngine = .init()
    ) {
        self.captureService = captureService
        self.axIndexer = axIndexer
        self.visionDetector = visionDetector
        self.fusionEngine = fusionEngine
    }

    public func run(mode: CaptureMode) async throws -> SmartScreenshotResult {
        let capture = try captureService.capture(mode)

        async let axRaw = try? axIndexer.indexFrontmostWindow()
        async let visionRaw = try? visionDetector.detectElements(in: capture.image)

        let axElements = (await axRaw)?.map(toIndexedElement(from:)) ?? []
        let visionElements = (await visionRaw) ?? []

        let fused = fusionEngine.fuse(axElements: axElements, visionElements: visionElements)
        return SmartScreenshotResult(capture: capture, elements: fused)
    }

    private func toIndexedElement(from element: AXIndexedElement) -> IndexedElement {
        IndexedElement(
            role: mapRole(element.role),
            frame: element.frame,
            text: element.text,
            source: .ax,
            confidence: 1
        )
    }

    private func mapRole(_ axRole: String) -> IndexedRole {
        switch axRole {
        case "AXButton", "AXPopUpButton", "AXRadioButton":
            return .button
        case "AXTextField":
            return .textField
        case "AXCheckBox":
            return .checkbox
        case "AXLink":
            return .link
        case "AXMenuItem":
            return .menuItem
        default:
            return .unknown
        }
    }
}
