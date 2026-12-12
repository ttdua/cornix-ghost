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

extension Fixtures {
    /// Entropy keycode list as `(code, QMK name)` pairs from `entropy-keycodes.csv` (`0xCODE,QMK_NAME` lines).
    static func entropyKeycodes() throws -> [(code: UInt16, name: String)] {
        let text = try String(contentsOf: directory.appendingPathComponent("entropy-keycodes.csv"), encoding: .utf8)
        return text.split(whereSeparator: \.isNewline).compactMap { line in
            let parts = line.split(separator: ",", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2, parts[0].hasPrefix("0x"), let code = UInt16(parts[0].dropFirst(2), radix: 16) else { return nil }
            return (code, parts[1])
        }
    }
}
