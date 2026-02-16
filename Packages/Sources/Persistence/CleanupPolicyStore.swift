import Foundation

public protocol CleanupPolicyStoring {
    func load() -> ArtifactCleanupPolicy
    func save(_ policy: ArtifactCleanupPolicy)
}

public final class UserDefaultsCleanupPolicyStore: CleanupPolicyStoring {
    private enum Keys {
        static let sessionDays = "cleanup.sessionMaxAgeDays"
        static let exportDays = "cleanup.exportMaxAgeDays"
        static let maxBytes = "cleanup.maxTotalBytes"
    }

    private let defaults: UserDefaults
    private let fallback: ArtifactCleanupPolicy

    public init(
        defaults: UserDefaults = .standard,
        fallback: ArtifactCleanupPolicy = .init(
            sessionMaxAgeDays: 14,
            exportMaxAgeDays: 30,
            maxTotalBytes: 2 * 1024 * 1024 * 1024
        )
    ) {
        self.defaults = defaults
        self.fallback = fallback
    }

    public func load() -> ArtifactCleanupPolicy {
        let session = defaults.object(forKey: Keys.sessionDays) as? Int
        let export = defaults.object(forKey: Keys.exportDays) as? Int
        let maxBytes = defaults.object(forKey: Keys.maxBytes) as? Int64

        guard let session, let export, let maxBytes else {
            return fallback
        }

        return ArtifactCleanupPolicy(
            sessionMaxAgeDays: max(0, session),
            exportMaxAgeDays: max(0, export),
            maxTotalBytes: max(0, maxBytes)
        )
    }

    public func save(_ policy: ArtifactCleanupPolicy) {
        defaults.set(policy.sessionMaxAgeDays, forKey: Keys.sessionDays)
        defaults.set(policy.exportMaxAgeDays, forKey: Keys.exportDays)
        defaults.set(policy.maxTotalBytes, forKey: Keys.maxBytes)
    }
}
