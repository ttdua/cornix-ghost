import Foundation

#if DEBUG
enum FixtureImportError: Error, Equatable {
    /// A fixture file is missing or unreadable; the payload is its file name.
    case unreadableFile(String)
    /// The fixture files exist but do not form a valid layout.
    case invalidLayout(String)
    /// The layout could not be written to the cache.
    case cacheWriteFailed(String)

    var message: String {
        switch self {
        case .unreadableFile(let name): "cannot read \(name)"
        case .invalidLayout(let reason): "invalid layout: \(reason)"
        case .cacheWriteFailed(let reason): "cannot write cache: \(reason)"
        }
    }
}

/// Debug-only seeding of the layout cache from the Cornix fixture files in a directory.
enum FixtureImport {
    static let definitionName = "cornix-vial-definition.json"
    static let keymapName = "cornix-keymap.bin"
    /// The definition carries no UID; this is the UID of the keyboard the fixtures were read from.
    static let fixtureUID = "ea4c379db209bcb9"

    static func run(dir: URL, cache: LayoutCache) -> Result<Void, FixtureImportError> {
        let definition: Data
        let keymap: Data
        do {
            definition = try Data(contentsOf: dir.appendingPathComponent(definitionName))
        } catch {
            return .failure(.unreadableFile(definitionName))
        }
        do {
            keymap = try Data(contentsOf: dir.appendingPathComponent(keymapName))
        } catch {
            return .failure(.unreadableFile(keymapName))
        }
        let layout: VialLayout
        do {
            layout = try VialLayout.decode(definition: definition, keymap: keymap, uid: fixtureUID)
        } catch {
            return .failure(.invalidLayout(String(describing: error)))
        }
        do {
            try cache.save(layout)
        } catch {
            return .failure(.cacheWriteFailed(error.localizedDescription))
        }
        return .success(())
    }
}
#endif
