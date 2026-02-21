import SwiftUI
import AppKit

struct MenuBarMenuView: View {
    @Environment(\.openWindow) private var openWindow
    @ObservedObject var appController: AppController

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button("Open Main Window") {
                openMainWindow()
            }

            Button("Capture Now") {
                appController.captureNow()
            }

            Button("Capture Region") {
                appController.captureRegion()
            }

            Button("Send Selected Session to IDE") {
                appController.sendSelectedSessionToIDE()
            }

            Button("Export Selected Session Package") {
                appController.exportSelectedSessionPackage()
            }

            Button("Run Cleanup Now") {
                appController.runCleanupNow()
            }

            Button("Toggle Dock") {
                appController.toggleDockVisibility()
            }

            Divider()

            Text("\(appController.captureViewModel.permissionText)")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Button("Open Screen Recording Settings") {
                appController.captureViewModel.openScreenRecordingSettings()
            }

            Button("Open Accessibility Settings") {
                appController.captureViewModel.openAccessibilitySettings()
            }

            Divider()

            Text(appController.bridgeStatusText)
                .font(.footnote)
                .foregroundStyle(.secondary)

            Text("Bridge: \(appController.bridgeEndpointText)")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Text("Token: \(appController.bridgeTokenPreview)")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Button("Rotate Bridge Token") {
                appController.rotateBridgeToken()
            }

            Divider()

            Text("Retention Settings")
                .font(.footnote.weight(.semibold))

            Stepper(
                value: $appController.cleanupSessionDays,
                in: 1...365
            ) {
                Text("Sessions: \(appController.cleanupSessionDays)d")
                    .font(.caption)
            }

            Stepper(
                value: $appController.cleanupExportDays,
                in: 1...365
            ) {
                Text("Exports: \(appController.cleanupExportDays)d")
                    .font(.caption)
            }

            Stepper(
                value: $appController.cleanupMaxSizeGB,
                in: 1...500
            ) {
                Text("Max Size: \(appController.cleanupMaxSizeGB)GB")
                    .font(.caption)
            }

            Button("Save Retention Settings") {
                appController.saveCleanupPolicy()
            }
        }
        .padding(6)
        .onAppear {
            appController.start(openMainWindow: openMainWindow)
        }
    }

    private func openMainWindow() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}
