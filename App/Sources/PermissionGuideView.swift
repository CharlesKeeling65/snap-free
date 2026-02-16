import SwiftUI
import SnapSystem

struct PermissionGuideView: View {
    let snapshot: PermissionSnapshot
    let openScreenRecording: () -> Void
    let openAccessibility: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Permission Guide")
                .font(.headline)

            if snapshot.screenRecording != .granted {
                HStack {
                    Text("Screen Recording is required for capture.")
                    Spacer()
                    Button("Open Settings", action: openScreenRecording)
                }
            }

            if snapshot.accessibility != .granted {
                HStack {
                    Text("Accessibility improves indexing accuracy.")
                    Spacer()
                    Button("Open Settings", action: openAccessibility)
                }
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.orange.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
