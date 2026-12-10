import Foundation
import Testing
@testable import CornixGhost

@Suite struct LayoutCacheTests {
    private func withTempDirectory<T>(_ body: (URL) throws -> T) throws -> T {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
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

    @Test func saveRejectsInvalidUID() throws {
        try withTempDirectory { root in
            let dir = root.appendingPathComponent("cache", isDirectory: true)
            let cache = LayoutCache(directory: dir)
            let escaping = copy(try fixtureLayout(), uid: "../../x")
            #expect(throws: (any Error).self) { try cache.save(escaping) }
            #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("x.json").path))
            #expect(!FileManager.default.fileExists(atPath: dir.path))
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

    /// Same UID as `layout`, different contents.
    private func changed(_ layout: VialLayout) -> VialLayout {
        VialLayout(
            uid: layout.uid,
            name: layout.name + " edited",
            firmware: layout.firmware,
            rows: layout.rows,
            cols: layout.cols,
            keymap: layout.keymap,
            customKeycodes: layout.customKeycodes,
            kle: layout.kle
        )
    }

    @Test func dateOfStoredLayout() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let layout = try fixtureLayout()
            #expect(cache.date(uid: layout.uid) == nil)
            try cache.save(layout)
            let date = try #require(cache.date(uid: layout.uid))
            #expect(abs(date.timeIntervalSinceNow) < 1)
        }
    }

    @Test func dateNilForInvalidUID() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            try cache.save(try fixtureLayout())
            #expect(cache.date(uid: "../\(Fixtures.uid)") == nil)
        }
    }

    @Test func saveIfChangedUnchangedKeepsFile() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let layout = try fixtureLayout()
            try cache.save(layout)
            let file = dir.appendingPathComponent("layouts/\(layout.uid).json")
            let old = Date(timeIntervalSince1970: 1_000_000)
            try FileManager.default.setAttributes([.modificationDate: old], ofItemAtPath: file.path)

            #expect(try cache.saveIfChanged(layout) == false)
            #expect(cache.date(uid: layout.uid) == old)
        }
    }

    @Test func saveIfChangedUnchangedRestoresLastUsed() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let first = try fixtureLayout()
            let second = copy(first, uid: "0123456789abcdef")
            try cache.save(first)
            try cache.save(second)

            #expect(try cache.saveIfChanged(first) == false)
            #expect(cache.lastUsed() == first)
        }
    }

    @Test func saveWithoutMarkingKeepsLastUsed() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let first = try fixtureLayout()
            let second = copy(first, uid: "0123456789abcdef")
            try cache.save(first)
            #expect(try cache.saveIfChanged(second, markLastUsed: false))
            #expect(cache.lastUsedUID() == first.uid)
            #expect(cache.load(uid: second.uid) == second)
            #expect(try cache.saveIfChanged(second, markLastUsed: false) == false)
            #expect(cache.lastUsedUID() == first.uid)
        }
    }

    @Test func lastUsedUIDReadsOnlyTheFile() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            #expect(cache.lastUsedUID() == nil)
            try cache.save(try fixtureLayout())
            #expect(cache.lastUsedUID() == Fixtures.uid)
            try Data("../x".utf8).write(to: dir.appendingPathComponent("last-used"))
            #expect(cache.lastUsedUID() == nil)
        }
    }

    @Test func saveIfChangedChangedSaves() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let layout = try fixtureLayout()
            try cache.save(layout)
            let edited = changed(layout)

            #expect(try cache.saveIfChanged(edited) == true)
            #expect(cache.load(uid: layout.uid) == edited)
        }
    }

    @Test func saveIfChangedAbsentSaves() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let layout = try fixtureLayout()
            #expect(try cache.saveIfChanged(layout) == true)
            #expect(cache.lastUsed() == layout)
        }
    }

    @Test func saveIfChangedRejectsInvalidUID() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let escaping = copy(try fixtureLayout(), uid: "../../x")
            #expect(throws: (any Error).self) { try cache.saveIfChanged(escaping) }
        }
    }

#if DEBUG
    /// Creates `dir/fixture` holding the definition and, when given, the keymap bytes.
    private func writeFixture(in dir: URL, keymap: Data?) throws -> URL {
        let fixture = dir.appendingPathComponent("fixture", isDirectory: true)
        try FileManager.default.createDirectory(at: fixture, withIntermediateDirectories: true)
        try Fixtures.definition().write(to: fixture.appendingPathComponent(FixtureImport.definitionName))
        if let keymap {
            try keymap.write(to: fixture.appendingPathComponent(FixtureImport.keymapName))
        }
        return fixture
    }

    @Test func importSeeds() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let result = FixtureImport.run(dir: Fixtures.directory, cache: cache)
            guard case .success = result else {
                Issue.record("expected import success, got \(result)")
                return
            }
            let file = dir.appendingPathComponent("layouts/\(FixtureImport.fixtureUID).json")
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

    @Test func importRejectsTruncatedKeymap() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let keymap = Data(try Fixtures.keymap().dropLast(2))
            let fixture = try writeFixture(in: dir, keymap: keymap)

            let result = FixtureImport.run(dir: fixture, cache: cache)
            guard case .failure(.invalidLayout) = result else {
                Issue.record("expected invalidLayout, got \(result)")
                return
            }
            #expect(!FileManager.default.fileExists(atPath: dir.appendingPathComponent("layouts").path))
        }
    }

    @Test func importFailsOnMissingKeymap() throws {
        try withTempDirectory { dir in
            let cache = LayoutCache(directory: dir)
            let fixture = try writeFixture(in: dir, keymap: nil)

            let result = FixtureImport.run(dir: fixture, cache: cache)
            guard case .failure(.unreadableFile(let name)) = result else {
                Issue.record("expected unreadableFile, got \(result)")
                return
            }
            #expect(name == FixtureImport.keymapName)
            #expect(!FileManager.default.fileExists(atPath: dir.appendingPathComponent("layouts").path))
        }
    }
#endif
}
