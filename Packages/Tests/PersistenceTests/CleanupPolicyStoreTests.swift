import Foundation
import XCTest
@testable import Persistence

final class CleanupPolicyStoreTests: XCTestCase {
    func test_storeReturnsFallbackWhenNoSavedValue() {
        let suiteName = "cleanup-policy-test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let fallback = ArtifactCleanupPolicy(sessionMaxAgeDays: 7, exportMaxAgeDays: 15, maxTotalBytes: 1234)
        let store = UserDefaultsCleanupPolicyStore(defaults: defaults, fallback: fallback)

        XCTAssertEqual(store.load(), fallback)
    }

    func test_storePersistsAndLoadsPolicy() {
        let suiteName = "cleanup-policy-test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let store = UserDefaultsCleanupPolicyStore(defaults: defaults)
        let policy = ArtifactCleanupPolicy(sessionMaxAgeDays: 21, exportMaxAgeDays: 60, maxTotalBytes: 987_654)
        store.save(policy)

        XCTAssertEqual(store.load(), policy)
    }
}
