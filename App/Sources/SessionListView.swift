import Core
import SwiftUI

struct SessionListView: View {
    @ObservedObject var viewModel: CaptureViewModel
    @State private var appBundleFilter: String = ""
    @State private var projectPathFilter: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sessions")
                .font(.headline)

            HStack(spacing: 8) {
                TextField("Bundle ID filter", text: $appBundleFilter)
                    .textFieldStyle(.roundedBorder)
                TextField("Project path prefix", text: $projectPathFilter)
                    .textFieldStyle(.roundedBorder)
                Button("Apply") {
                    viewModel.refreshSessions(
                        appBundleID: appBundleFilter.nilIfEmpty,
                        projectRootPathPrefix: projectPathFilter.nilIfEmpty
                    )
                }
                Button("Clear") {
                    appBundleFilter = ""
                    projectPathFilter = ""
                    viewModel.refreshSessions()
                }
            }

            List(viewModel.sessions, id: \.id, selection: $viewModel.selectedSessionID) { session in
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.windowTitle ?? session.appBundleID ?? "Unknown app")
                        .font(.subheadline.bold())
                    Text(session.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(session.projectRoot?.path ?? "No project root")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    viewModel.selectSession(id: session.id)
                }
            }
            .frame(minHeight: 220)
        }
        .onAppear {
            viewModel.refreshSessions()
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
