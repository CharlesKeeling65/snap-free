import SwiftUI

struct OverlayDockView: View {
    @ObservedObject var viewModel: CaptureViewModel
    let sendToIDE: () -> Void
    let openMainWindow: () -> Void
    let toggleDockVisibility: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button("Capture") {
                Task { await viewModel.captureFromHotkey() }
            }
            .buttonStyle(.borderedProminent)

            Button("Region") {
                Task { await viewModel.captureSelectedRegion() }
            }
            .buttonStyle(.bordered)

            Button("Open") {
                openMainWindow()
            }
            .buttonStyle(.bordered)

            Button("Send") {
                sendToIDE()
            }
            .buttonStyle(.bordered)

            Button("Permissions") {
                viewModel.openScreenRecordingSettings()
            }
            .buttonStyle(.bordered)

            Button("Hide") {
                toggleDockVisibility()
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}
