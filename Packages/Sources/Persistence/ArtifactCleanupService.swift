import Foundation

public struct ArtifactCleanupPolicy: Equatable {
    public let sessionMaxAgeDays: Int
    public let exportMaxAgeDays: Int
    public let maxTotalBytes: Int64

    public init(sessionMaxAgeDays: Int, exportMaxAgeDays: Int, maxTotalBytes: Int64) {
        self.sessionMaxAgeDays = sessionMaxAgeDays
        self.exportMaxAgeDays = exportMaxAgeDays
        self.maxTotalBytes = maxTotalBytes
    }
}

public struct ArtifactCleanupReport: Equatable {
    public let deletedItemCount: Int
    public let deletedBytes: Int64
    public let remainingTotalBytes: Int64

    public init(deletedItemCount: Int, deletedBytes: Int64, remainingTotalBytes: Int64) {
        self.deletedItemCount = deletedItemCount
        self.deletedBytes = deletedBytes
        self.remainingTotalBytes = remainingTotalBytes
    }
}

public final class ArtifactCleanupService {
    private let fileManager: FileManager
    private let now: () -> Date

    public init(fileManager: FileManager = .default, now: @escaping () -> Date = Date.init) {
        self.fileManager = fileManager
        self.now = now
    }

    public func cleanup(root: URL, policy: ArtifactCleanupPolicy) throws -> ArtifactCleanupReport {
        let sessionsRoot = root.appendingPathComponent("Sessions", isDirectory: true)
        let exportsRoot = root.appendingPathComponent("Exports", isDirectory: true)

        var items = try collectItems(in: sessionsRoot, kind: .session)
        items += (try collectItems(in: exportsRoot, kind: .export))

        var deletedCount = 0
        var deletedBytes: Int64 = 0
        let current = now()

        // Phase 1: age-based cleanup
        var kept: [CleanupItem] = []
        for item in items {
            let maxAgeDays = item.kind == .session ? policy.sessionMaxAgeDays : policy.exportMaxAgeDays
            let maxAge = TimeInterval(max(maxAgeDays, 0)) * 24 * 60 * 60
            let age = max(0, current.timeIntervalSince(item.modifiedAt))
            if age > maxAge {
                try remove(item)
                deletedCount += 1
                deletedBytes += item.sizeBytes
            } else {
                kept.append(item)
            }
        }

        // Phase 2: size-based cleanup (oldest first)
        var remainingBytes = kept.reduce(Int64(0)) { $0 + $1.sizeBytes }
        if remainingBytes > policy.maxTotalBytes {
            let sorted = kept.sorted(by: { $0.modifiedAt < $1.modifiedAt })
            var survivors: [CleanupItem] = []
            for item in sorted {
                if remainingBytes > policy.maxTotalBytes {
                    try remove(item)
                    deletedCount += 1
                    deletedBytes += item.sizeBytes
                    remainingBytes -= item.sizeBytes
                } else {
                    survivors.append(item)
                }
            }
            kept = survivors
        }

        remainingBytes = kept.reduce(Int64(0)) { $0 + $1.sizeBytes }
        return ArtifactCleanupReport(
            deletedItemCount: deletedCount,
            deletedBytes: deletedBytes,
            remainingTotalBytes: remainingBytes
        )
    }

    private func collectItems(in root: URL, kind: CleanupItem.Kind) throws -> [CleanupItem] {
        guard fileManager.fileExists(atPath: root.path) else {
            return []
        }

        let urls = try fileManager.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )

        var items: [CleanupItem] = []
        for url in urls {
            let values = try url.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey])
            guard values.isDirectory == true else { continue }
            let size = try directorySize(url)
            let modified = values.contentModificationDate ?? now()
            items.append(.init(url: url, kind: kind, sizeBytes: size, modifiedAt: modified))
        }

        return items
    }

    private func directorySize(_ directory: URL) throws -> Int64 {
        guard let enumerator = fileManager.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
            guard values.isRegularFile == true else { continue }
            total += Int64(values.fileSize ?? 0)
        }

        return total
    }

    private func remove(_ item: CleanupItem) throws {
        if fileManager.fileExists(atPath: item.url.path) {
            try fileManager.removeItem(at: item.url)
        }
    }
}

private struct CleanupItem {
    enum Kind {
        case session
        case export
    }

    let url: URL
    let kind: Kind
    let sizeBytes: Int64
    let modifiedAt: Date
}
