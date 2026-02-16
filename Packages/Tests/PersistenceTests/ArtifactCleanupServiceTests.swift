import Foundation
import XCTest
@testable import Persistence

final class ArtifactCleanupServiceTests: XCTestCase {
    func test_cleanupRemovesItemsOlderThanPolicy() throws {
        let root = try makeTempRoot()
        let sessions = root.appendingPathComponent("Sessions", isDirectory: true)
        let exports = root.appendingPathComponent("Exports", isDirectory: true)
        try FileManager.default.createDirectory(at: sessions, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: exports, withIntermediateDirectories: true)

        let oldSession = try createItem(parent: sessions, name: "old-session", size: 32, ageDays: 40)
        let newSession = try createItem(parent: sessions, name: "new-session", size: 32, ageDays: 1)
        let oldExport = try createItem(parent: exports, name: "old-export", size: 32, ageDays: 45)

        let cleaner = ArtifactCleanupService()
        let report = try cleaner.cleanup(
            root: root,
            policy: .init(sessionMaxAgeDays: 14, exportMaxAgeDays: 30, maxTotalBytes: 10_000)
        )

        XCTAssertFalse(FileManager.default.fileExists(atPath: oldSession.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: oldExport.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: newSession.path))
        XCTAssertGreaterThan(report.deletedItemCount, 0)
    }

    func test_cleanupShrinksByTotalSizeUsingOldestFirst() throws {
        let root = try makeTempRoot()
        let sessions = root.appendingPathComponent("Sessions", isDirectory: true)
        try FileManager.default.createDirectory(at: sessions, withIntermediateDirectories: true)

        let oldest = try createItem(parent: sessions, name: "s1", size: 70, ageDays: 10)
        let mid = try createItem(parent: sessions, name: "s2", size: 60, ageDays: 5)
        let newest = try createItem(parent: sessions, name: "s3", size: 50, ageDays: 1)

        let cleaner = ArtifactCleanupService()
        let report = try cleaner.cleanup(
            root: root,
            policy: .init(sessionMaxAgeDays: 365, exportMaxAgeDays: 365, maxTotalBytes: 90)
        )

        XCTAssertFalse(FileManager.default.fileExists(atPath: oldest.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: mid.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: newest.path))
        XCTAssertLessThanOrEqual(report.remainingTotalBytes, 90)
    }

    private func makeTempRoot() throws -> URL {
        let root = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private func createItem(parent: URL, name: String, size: Int, ageDays: Int) throws -> URL {
        let item = parent.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: item, withIntermediateDirectories: true)
        let payload = Data(repeating: 1, count: size)
        let payloadPath = item.appendingPathComponent("payload.bin")
        try payload.write(to: payloadPath)

        let date = Calendar.current.date(byAdding: .day, value: -ageDays, to: Date()) ?? Date()
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: item.path)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: payloadPath.path)
        return item
    }
}
