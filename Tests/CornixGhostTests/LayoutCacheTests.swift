import Foundation
import Testing
@testable import CornixGhost

@Suite struct LayoutCacheTests {
    private func withTempDirectory<T>(_ body: (URL) throws -> T) rethrows -> T {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        return try body(dir)
    }

    private func fixtureLayout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    /// Same contents as `layout` under another UID.
    private func copy(_ layout: VialLayout, uid: String) -> VialLayout {
        VialLayout(
            uid: uid,
            name: layout.name,
            firmware: layout.firmware,
            rows: layout.rows,
            cols: layout.cols,
            keymap: layout.keymap,
            customKeycodes: layout.customKeycodes,
            kle: layout.kle
        )
    }

    @Test func roundTrip() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let layout = try fixtureLayout()
            try cache.save(layout)
            #expect(cache.load(uid: layout.uid) == layout)
        }
    }

    @Test func lastUsed() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let first = try fixtureLayout()
            let second = copy(first, uid: "0123456789abcdef")
            try cache.save(first)
            try cache.save(second)
            #expect(cache.lastUsed() == second)
        }
    }

    @Test func corruptOrMissing() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            #expect(cache.lastUsed() == nil)
            #expect(cache.load(uid: Fixtures.uid) == nil)
            #expect(cache.load(uid: "../escape") == nil)

            let layout = try fixtureLayout()
            try cache.save(layout)
            let layoutFile = dir.appendingPathComponent("layouts/\(layout.uid).json")
            try Data("not json".utf8).write(to: layoutFile)
            #expect(cache.lastUsed() == nil)

            try Data("garbage ../../x".utf8).write(to: dir.appendingPathComponent("last-used"))
            #expect(cache.lastUsed() == nil)
        }
        let missingDir = URL(fileURLWithPath: "/nonexistent-cornix-cache-\(UUID().uuidString)")
        #expect(LayoutCache(directory: missingDir).lastUsed() == nil)
    }

    @Test func importSeeds() {
        withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let result = FixtureImport.run(dir: Fixtures.directory, cache: cache)
            guard case .success = result else {
                Issue.record("expected import success, got \(result)")
                return
            }
            let file = dir.appendingPathComponent("layouts/ea4c379db209bcb9.json")
            #expect(FileManager.default.fileExists(atPath: file.path))
            #expect(cache.lastUsed()?.uid == Fixtures.uid)
        }
    }

    @Test func importFails() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let empty = dir.appendingPathComponent("fixture", isDirectory: true)
            try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)

            let result = FixtureImport.run(dir: empty, cache: cache)
            guard case .failure(.unreadableFile(let name)) = result else {
                Issue.record("expected unreadableFile, got \(result)")
                return
            }
            #expect(name == "cornix-vial-definition.json")
            #expect(cache.lastUsed() == nil)
            #expect(!FileManager.default.fileExists(atPath: dir.appendingPathComponent("layouts").path))
        }
    }
}
