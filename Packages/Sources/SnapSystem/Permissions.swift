import ApplicationServices
import Foundation

public enum PermissionState: String, Equatable, Codable {
    case unknown
    case denied
    case granted
    case restricted
}

public struct PermissionSnapshot: Equatable {
    public let screenRecording: PermissionState
    public let accessibility: PermissionState

    public init(screenRecording: PermissionState, accessibility: PermissionState) {
        self.screenRecording = screenRecording
        self.accessibility = accessibility
    }
}

public enum PipelineMode: Equatable {
    case hybrid
    case visionOnly(reason: String)
    case blocked(reason: String)
}

public struct PermissionResolution: Equatable {
    public let mode: PipelineMode

    public init(mode: PipelineMode) {
        self.mode = mode
    }
}

public protocol PermissionChecking {
    func currentSnapshot() -> PermissionSnapshot
}

public struct SystemPermissionChecker: PermissionChecking {
    public init() {}

    public func currentSnapshot() -> PermissionSnapshot {
        PermissionSnapshot(
            screenRecording: screenRecordingState(),
            accessibility: accessibilityState()
        )
    }

    private func screenRecordingState() -> PermissionState {
        if #available(macOS 10.15, *) {
            return CGPreflightScreenCaptureAccess() ? .granted : .denied
        }
        return .unknown
    }

    private func accessibilityState() -> PermissionState {
        AXIsProcessTrusted() ? .granted : .denied
    }
}

public struct PermissionStateMachine {
    public init() {}

    public func resolve(_ snapshot: PermissionSnapshot) -> PermissionResolution {
        guard snapshot.screenRecording == .granted else {
            return .init(mode: .blocked(reason: "Screen Recording permission is required"))
        }

        guard snapshot.accessibility == .granted else {
            return .init(mode: .visionOnly(reason: "Accessibility permission missing, fallback to vision-only"))
        }

        return .init(mode: .hybrid)
    }
}
