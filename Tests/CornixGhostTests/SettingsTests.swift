import Foundation
import Testing
@testable import CornixGhost

@Suite struct SettingsTests {
    /// A fresh, isolated defaults domain so tests never touch the user's preferences.
    private func withDefaults<T>(_ body: (UserDefaults) throws -> T) throws -> T {
        let suite = "cornix-ghost-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        return try body(defaults)
    }

    @Test func hideWhenUnpluggedDefaultsToFalse() throws {
        try withDefaults { defaults in
            #expect(Settings(defaults: defaults).hideWhenUnplugged == false)
        }
    }

    @Test func hideWhenUnpluggedPersists() throws {
        try withDefaults { defaults in
            Settings(defaults: defaults).hideWhenUnplugged = true
            #expect(Settings(defaults: defaults).hideWhenUnplugged == true)
        }
    }
}
