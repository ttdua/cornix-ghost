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

    @Test func freshInstallDefaultsToLightShowLayers() throws {
        try withDefaults { defaults in
            let settings = Settings(defaults: defaults)
            #expect(settings.displayMode == .lightShowLayers)
            #expect(defaults.string(forKey: "displayMode") == "lightShowLayers")
        }
    }

    @Test func storedPanelMigratesToFullLayout() throws {
        try withDefaults { defaults in
            defaults.set("panel", forKey: "displayMode")
            #expect(Settings(defaults: defaults).displayMode == .fullLayout)
            #expect(defaults.string(forKey: "displayMode") == "fullLayout")
        }
    }

    @Test func storedHudKept() throws {
        try withDefaults { defaults in
            defaults.set("hud", forKey: "displayMode")
            #expect(Settings(defaults: defaults).displayMode == .hud)
            #expect(defaults.string(forKey: "displayMode") == "hud")
        }
    }

    @Test func unknownModeFallsBackAndIsStored() throws {
        try withDefaults { defaults in
            defaults.set("bogus", forKey: "displayMode")
            #expect(Settings(defaults: defaults).displayMode == .lightShowLayers)
            #expect(defaults.string(forKey: "displayMode") == "lightShowLayers")
        }
    }

    @Test func baseGhostDefault() throws {
        try withDefaults { defaults in
            let settings = Settings(defaults: defaults)
            #expect(settings.showBaseGhost == false)
        }
    }

    @Test func baseGhostPersists() throws {
        try withDefaults { defaults in
            let first = Settings(defaults: defaults)
            first.showBaseGhost = true
            let reloaded = Settings(defaults: defaults)
            #expect(reloaded.showBaseGhost == true)
        }
    }

    @Test func hudPlacementPersistsAcrossInstances() throws {
        try withDefaults { defaults in
            let placement = Placement(anchor: .bottomRight, marginX: 12, marginY: 34)
            Settings(defaults: defaults).hudPlacement = placement
            #expect(Settings(defaults: defaults).hudPlacement == placement)
        }
    }

    @Test func hudAndBoardPlacementIndependent() throws {
        try withDefaults { defaults in
            let board = Placement(anchor: .topLeft, marginX: 1, marginY: 2)
            let hud = Placement(anchor: .bottomRight, marginX: 3, marginY: 4)
            let settings = Settings(defaults: defaults)
            settings.placement = board
            settings.hudPlacement = hud
            #expect(Settings(defaults: defaults).placement == board)
            #expect(Settings(defaults: defaults).hudPlacement == hud)
        }
    }

    @Test func hideWhenUnpluggedPersists() throws {
        try withDefaults { defaults in
            Settings(defaults: defaults).hideWhenUnplugged = true
            #expect(Settings(defaults: defaults).hideWhenUnplugged == true)
        }
    }
}

@Suite struct WelcomeSettingsTests {
    @Test func hasSeenWelcomeDefaultsFalseAndPersists() throws {
        let suite = "cornix-ghost-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = Settings(defaults: defaults)
        #expect(settings.hasSeenWelcome == false)
        settings.hasSeenWelcome = true
        #expect(defaults.bool(forKey: "hasSeenWelcome"))
        #expect(Settings(defaults: defaults).hasSeenWelcome)
    }
}
