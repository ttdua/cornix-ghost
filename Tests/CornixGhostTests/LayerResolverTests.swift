import Foundation
import Testing
@testable import CornixGhost

@Suite struct LayerResolverTests {
    static let trns: UInt16 = 0x0001
    static let keyQ: UInt16 = 0x0014
    static let mo1: UInt16 = 0x5220 + 1

    /// One key per layer at (0,0).
    static func layout(_ codes: [UInt16]) -> VialLayout {
        VialLayout(uid: "u", name: "", firmware: "", rows: 1, cols: 1,
                   keymap: codes.map { [[$0]] }, customKeycodes: [], kle: Data("[]".utf8))
    }

    @Test func transparentFallsToLowerLayer() {
        let l = Self.layout([Self.keyQ, Self.trns])
        #expect(LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0)
            == ResolvedKey(legend: "Q", dimmed: true, tintLayer: nil))
    }

    @Test func opaqueKeyNotDimmed() {
        let l = Self.layout([Self.keyQ, Self.trns])
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0)
            == ResolvedKey(legend: "Q", dimmed: false, tintLayer: nil))
    }

    @Test func twoTransparentLayersFallToZero() {
        let l = Self.layout([Self.keyQ, Self.trns, Self.trns])
        let r = LayerResolver.resolve(layout: l, layer: 2, row: 0, col: 0)
        #expect(r.legend == "Q" && r.dimmed)
    }

    @Test func allTransparentIsEmpty() {
        let l = Self.layout([Self.trns, Self.trns])
        #expect(LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0)
            == ResolvedKey(legend: "", dimmed: false, tintLayer: nil))
    }

    @Test func layerKeyTints() {
        let l = Self.layout([Self.mo1, Self.keyQ])
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0).tintLayer == 1)
    }

    @Test func outOfRangeIsEmpty() {
        let l = Self.layout([Self.keyQ])
        let empty = ResolvedKey(legend: "", dimmed: false, tintLayer: nil)
        #expect(LayerResolver.resolve(layout: l, layer: 5, row: 0, col: 0) == empty)
        #expect(LayerResolver.resolve(layout: l, layer: -1, row: 0, col: 0) == empty)
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 3, col: 0) == empty)
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: -2) == empty)
    }

    @Test func paletteWrapsModuloTen() {
        #expect(LayerPalette.color(for: 3) == LayerPalette.color(for: 13))
        #expect(LayerPalette.color(for: 0) != LayerPalette.color(for: 1))
    }
}
