import Foundation
import Testing
@testable import CornixGhost

@Suite struct LayerActionTests {
    private static let layerKeys = KeycodeLegends.Range.layerKeys.lowerBound

    @Test func momentaryFromLayerKey() {
        #expect(LayerAction.decode(0x5221) == .momentary(1))
    }

    @Test func layerKeyFamilies() {
        #expect(LayerAction.decode(0x5200) == .to(0))
        #expect(LayerAction.decode(0x5220) == .momentary(0))
        #expect(LayerAction.decode(0x5240) == .defaultLayer(0))
        #expect(LayerAction.decode(0x5260) == .toggle(0))
        #expect(LayerAction.decode(0x5280) == .oneShot(0))
        #expect(LayerAction.decode(0x52C0) == .tapToggle(0))
        #expect(LayerAction.decode(Self.layerKeys + 0x20 + 2) == .momentary(2))
    }

    @Test func layerTapFromLayerTapRange() {
        #expect(LayerAction.decode(0x4204) == .layerTap(2))
    }

    @Test func plainKeysAreNotLayerActions() {
        #expect(LayerAction.decode(0x0014) == nil)
        #expect(LayerAction.decode(0x00E0) == nil)
        #expect(LayerAction.decode(0x52A0) == nil)
    }

    @Test func isModifierForPlainModifiers() {
        #expect(LayerAction.isModifier(0x00E0))
        #expect(LayerAction.isModifier(0x00E7))
        #expect(!LayerAction.isModifier(0x00E8))
        #expect(!LayerAction.isModifier(0x0014))
    }

    @Test func isModifierForOneShotModifier() {
        #expect(LayerAction.isModifier(0x52A1))
    }

    @Test func wrappedModifiersAreNotModifiers() {
        #expect(!LayerAction.isModifier(0x0806)) // LGUI(KC_C)
    }
}

@Suite struct LayerActionFixtureTests {
    static func keymap() throws -> [[[UInt16]]] {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid).keymap
    }

    @Test func fixtureMomentaryKeys() throws {
        let keymap = try Self.keymap()
        #expect(LayerAction.decode(keymap[0][3][4]) == .momentary(1))
        #expect(LayerAction.decode(keymap[0][3][3]) == .momentary(3))
    }

    @Test func fixturePositionsForLaterTests() throws {
        let keymap = try Self.keymap()
        #expect(keymap[1][0][1] == 0x021F)
        #expect(keymap[1][3][0] == 0x0001)
        #expect(keymap[0][3][0] == 0x00E0)
    }
}
