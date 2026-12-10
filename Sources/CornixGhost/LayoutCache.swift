import Foundation

/// Stores Vial layouts as `layouts/<uid>.json` plus a `last-used` file holding the UID of the layout to show at launch.
enum LayoutCacheError: Error, Equatable {
    /// The UID is not hex, so it cannot name a file inside `layouts/`.
    case invalidUID(String)
}

struct LayoutCache {
    /// Root folder; `layouts/` and `last-used` live directly inside it.
    let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    static var standard: LayoutCache {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return LayoutCache(directory: support.appendingPathComponent(AppInfo.supportDirectoryName, isDirectory: true))
    }

    private var layoutsDirectory: URL { directory.appendingPathComponent("layouts", isDirectory: true) }
    private var lastUsedFile: URL { directory.appendingPathComponent("last-used") }

    /// Writes the layout and marks it as last used. Writes are atomic, so a crash never leaves a half-written file.
    func save(_ layout: VialLayout) throws {
        try save(layout, markLastUsed: true)
    }

    private func save(_ layout: VialLayout, markLastUsed: Bool) throws {
        guard Self.isValidUID(layout.uid) else { throw LayoutCacheError.invalidUID(layout.uid) }
        try FileManager.default.createDirectory(at: layoutsDirectory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(layout)
        try data.write(to: layoutURL(uid: layout.uid), options: .atomic)
        if markLastUsed { try Data(layout.uid.utf8).write(to: lastUsedFile, options: .atomic) }
    }

    /// Saves only when no layout is stored for the UID or the stored one differs. An unchanged layout keeps its file
    /// (and modification date) and only rewrites `last-used` when it points elsewhere. Returns whether the layout was written.
    @discardableResult
    func saveIfChanged(_ layout: VialLayout, markLastUsed: Bool = true) throws -> Bool {
        guard Self.isValidUID(layout.uid) else { throw LayoutCacheError.invalidUID(layout.uid) }
        guard load(uid: layout.uid) != layout else {
            if markLastUsed, lastUsedUID() != layout.uid {
                try Data(layout.uid.utf8).write(to: lastUsedFile, options: .atomic)
            }
            return false
        }
        try save(layout, markLastUsed: markLastUsed)
        return true
    }

    /// Modification time of the stored layout file, or nil for an invalid UID or a missing file.
    func date(uid: String) -> Date? {
        guard Self.isValidUID(uid) else { return nil }
        return try? FileManager.default.attributesOfItem(atPath: layoutURL(uid: uid).path)[.modificationDate] as? Date
    }

    /// Returns nil for an invalid UID, a missing file, or a file that does not decode to that UID.
    func load(uid: String) -> VialLayout? {
        guard Self.isValidUID(uid),
              let data = try? Data(contentsOf: layoutURL(uid: uid)),
              let layout = try? JSONDecoder().decode(VialLayout.self, from: data),
              layout.uid == uid
        else { return nil }
        return layout
    }

    /// The UID in `last-used`, read without loading the layout; nil when the file is missing or not a valid UID.
    func lastUsedUID() -> String? {
        guard let text = try? String(contentsOf: lastUsedFile, encoding: .utf8) else { return nil }
        let uid = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return Self.isValidUID(uid) ? uid : nil
    }

    func lastUsed() -> VialLayout? {
        guard let text = try? String(contentsOf: lastUsedFile, encoding: .utf8) else { return nil }
        return load(uid: text.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func layoutURL(uid: String) -> URL {
        layoutsDirectory.appendingPathComponent("\(uid).json")
    }

    /// UIDs are hex strings; rejecting anything else keeps a corrupt `last-used` from escaping the cache folder.
    private static func isValidUID(_ uid: String) -> Bool {
        !uid.isEmpty && uid.allSatisfy(\.isHexDigit)
    }
}
