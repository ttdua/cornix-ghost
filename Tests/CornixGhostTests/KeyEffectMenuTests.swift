import Foundation
import Testing
@testable import CornixGhost

@Suite struct KeyEffectMenuTests {
    private func withSettings<T>(_ body: (Settings) throws -> T) throws -> T {
        let suite = "cornix-ghost-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        return try body(Settings(defaults: defaults))
    }

    @Test func colourModeItemsInOrder() {
        #expect(KeyEffectMenu.colourModes.map(\.title) == ["Layer Colours", "Rainbow"])
        #expect(KeyEffectMenu.colourModes.map(\.mode) == [.layerColors, .rainbow])
    }

    @Test func selectingColourModeChangesAndPersists() throws {
        let suite = "cornix-ghost-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = Settings(defaults: defaults)
        #expect(settings.keyColorMode == .layerColors)
        KeyEffectMenu.selectColourMode(.rainbow, settings: settings)
        #expect(settings.keyColorMode == .rainbow)
        #expect(Settings(defaults: defaults).keyColorMode == .rainbow)
    }

    @Test func toggleRipplesChangesAndPersists() throws {
        let suite = "cornix-ghost-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = Settings(defaults: defaults)
        #expect(settings.ripples == true)
        KeyEffectMenu.toggleRipples(settings: settings)
        #expect(settings.ripples == false)
        #expect(Settings(defaults: defaults).ripples == false)
    }
}
