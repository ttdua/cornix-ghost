import Foundation
import XCTest
@testable import CornixGhost

/// Models are decoded from JSON here, as in the app: most of them have no other initializer.
func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
    try JSONDecoder().decode(type, from: Data(json.utf8))
}

func decode<T: Decodable>(_ json: String) throws -> T {
    try decode(T.self, json)
}

enum Fixture {
    /// The repository root, found from this file (Tests/CornixGhostTests/Support.swift).
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// A real Voyager layout as Oryx returns it; the Linux and Windows tests use the same file.
    static func voyagerLayout() throws -> OryxLayout {
        let url = root.appendingPathComponent("cross/crates/core/tests/fixtures/voyager-Pm0KL-or7RDr.json")
        return try JSONDecoder().decode(OryxLayout.self, from: Data(contentsOf: url))
    }
}
