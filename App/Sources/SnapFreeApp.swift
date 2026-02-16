import SwiftUI

@main
struct SnapFreeApp: App {
    @StateObject private var appController = AppController()

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView(viewModel: appController.captureViewModel, appController: appController)
                .onAppear {
                    appController.start {
                        NSApp.activate(ignoringOtherApps: true)
                    }
                }
        }

        MenuBarExtra("snap-free", systemImage: "camera.viewfinder") {
            MenuBarMenuView(appController: appController)
        }
    }
}
