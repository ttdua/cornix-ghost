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

    /// Fresh settings list Unlock… with no shortcut; a saved set from before the action existed gets none either.
    @Test func unlockHotkeyHasNoShortcutOnFreshOrOldSettings() throws {
        try withDefaults { defaults in
            let fresh = Settings(defaults: defaults)
            #expect(fresh.shortcuts[.unlockLive] == nil)
            #expect(fresh.shortcuts[.toggleGhost] != nil)
            let old: [String: Shortcut?] = ["toggleGhost": .hyper(5, "G")]
            defaults.set(try JSONEncoder().encode(old), forKey: "shortcuts")
            #expect(Settings(defaults: defaults).shortcuts[.unlockLive] == nil)
        }
    }

    @Test func keyEffectDefaults() throws {
        try withDefaults { defaults in
            let settings = Settings(defaults: defaults)
            #expect(settings.ripples == true)
            #expect(settings.keyColorMode == .layerColors)
        }
    }

    @Test func keyEffectPersist() throws {
        try withDefaults { defaults in
            let first = Settings(defaults: defaults)
            first.ripples = false
            first.keyColorMode = .rainbow
            let reloaded = Settings(defaults: defaults)
            #expect(reloaded.ripples == false)
            #expect(reloaded.keyColorMode == .rainbow)
        }
    }

    @Test func lockKeyboardOnQuitDefaultsToFalseAndPersists() throws {
        try withDefaults { defaults in
            #expect(Settings(defaults: defaults).lockKeyboardOnQuit == false)
            Settings(defaults: defaults).lockKeyboardOnQuit = true
            #expect(Settings(defaults: defaults).lockKeyboardOnQuit == true)
        }
    }

    @Test func hideWhenUnpluggedPersists() throws {
        try withDefaults { defaults in
            Settings(defaults: defaults).hideWhenUnplugged = true
            #expect(Settings(defaults: defaults).hideWhenUnplugged == true)
        }
    }
}
