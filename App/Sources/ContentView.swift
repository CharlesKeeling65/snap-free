import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: CaptureViewModel
    @ObservedObject var appController: AppController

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
                    Button("Send to IDE") {
                        appController.sendSelectedSessionToIDE()
                    }
                    Button("Export Package") {
                        appController.exportSelectedSessionPackage()
                    }
                    Button("Run Cleanup") {
                        appController.runCleanupNow()
                    }
                    Button("Refresh Permissions") {
                        viewModel.refreshPermissions()
                    }
                }

                Text("Status: \(viewModel.statusText)")
                Text("Permissions: \(viewModel.permissionText)")
                    .foregroundStyle(.secondary)
                Text("\(appController.bridgeStatusText)")
                    .foregroundStyle(.secondary)
                Text("Bridge endpoint: \(appController.bridgeEndpointText)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("Bridge token: \(appController.bridgeTokenPreview)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let lastSessionPath = viewModel.lastSessionPath {
                    Text("Last Session: \(lastSessionPath)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let lastExportPath = viewModel.lastExportPath {
                    Text("Last Export: \(lastExportPath)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                GroupBox("Retention Settings") {
                    VStack(alignment: .leading, spacing: 8) {
                        Stepper(
                            value: $appController.cleanupSessionDays,
                            in: 1...365
                        ) {
                            Text("Session retention: \(appController.cleanupSessionDays) day(s)")
                        }
                        Stepper(
                            value: $appController.cleanupExportDays,
                            in: 1...365
                        ) {
                            Text("Export retention: \(appController.cleanupExportDays) day(s)")
                        }
                        Stepper(
                            value: $appController.cleanupMaxSizeGB,
                            in: 1...500
                        ) {
                            Text("Max storage: \(appController.cleanupMaxSizeGB) GB")
                        }
                        Button("Save Retention Settings") {
                            appController.saveCleanupPolicy()
                        }
                    }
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
