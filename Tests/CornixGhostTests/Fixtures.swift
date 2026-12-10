import Foundation

/// Loads the Cornix fixtures from `spike/fixtures/` in the repository root, so tests share one copy.
enum Fixtures {
    static let directory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // CornixGhostTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // repository root
        .appendingPathComponent("spike/fixtures", isDirectory: true)

    /// UID of the keyboard the fixtures were read from (the definition carries none).
    static let uid = "ea4c379db209bcb9"

    static func definition() throws -> Data {
        try Data(contentsOf: directory.appendingPathComponent("cornix-vial-definition.json"))
    }

    static func keymap() throws -> Data {
        try Data(contentsOf: directory.appendingPathComponent("cornix-keymap.bin"))
    }
}
