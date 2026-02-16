import SwiftUI
import SnapSystem

struct PermissionBadgeView: View {
    let title: String
    let state: PermissionState

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color(for: state))
                .frame(width: 8, height: 8)

            Text("\(title): \(label(for: state))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.gray.opacity(0.08))
        .clipShape(Capsule())
    }

    private func color(for state: PermissionState) -> Color {
        switch state {
        case .granted: return .green
        case .denied: return .red
        case .restricted: return .orange
        case .unknown: return .gray
        }
    }

    private func label(for state: PermissionState) -> String {
        switch state {
        case .granted: return "Granted"
        case .denied: return "Denied"
        case .restricted: return "Restricted"
        case .unknown: return "Unknown"
        }
    }
}
