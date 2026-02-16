import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: CaptureViewModel

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text("snap-free")
                    .font(.title2.bold())

                Text("Hotkey: Command + Shift + 2")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    Button("Capture Now") {
                        Task { await viewModel.captureFromHotkey() }
                    }
                    Button("Select Region") {
                        Task { await viewModel.captureSelectedRegion() }
                    }
                    Button("Refresh Permissions") {
                        viewModel.refreshPermissions()
                    }
                }

                Text("Status: \(viewModel.statusText)")
                Text("Permissions: \(viewModel.permissionText)")
                    .foregroundStyle(.secondary)
                if let lastSessionPath = viewModel.lastSessionPath {
                    Text("Last Session: \(lastSessionPath)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if viewModel.permissionSnapshot.screenRecording != .granted || viewModel.permissionSnapshot.accessibility != .granted {
                    PermissionGuideView(
                        snapshot: viewModel.permissionSnapshot,
                        onRetry: { viewModel.refreshPermissions() },
                        openScreenRecording: { viewModel.openScreenRecordingSettings() },
                        openAccessibility: { viewModel.openAccessibilitySettings() }
                    )
                }

                if let previewImage = viewModel.previewImage {
                    Image(nsImage: previewImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 340)
                        .border(Color.gray.opacity(0.2))
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.08))
                        .frame(height: 180)
                        .overlay(Text("No capture yet").foregroundStyle(.secondary))
                }

                if !viewModel.indexedElements.isEmpty {
                    List(Array(viewModel.indexedElements.enumerated()), id: \.offset) { idx, element in
                        Text("#\(idx + 1) \(element.role.rawValue) - \(element.text)")
                    }
                    .frame(height: 200)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            SessionListView(viewModel: viewModel)
                .frame(width: 340)
        }
        .padding(16)
        .frame(minWidth: 1100, minHeight: 720)
    }
}
