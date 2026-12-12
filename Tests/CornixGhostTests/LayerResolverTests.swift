import AppKit
import Foundation
import Testing
@testable import CornixGhost

@Suite struct LayerResolverTests {
    static let trns: UInt16 = 0x0001
    static let keyQ: UInt16 = 0x0014
    static let mo1: UInt16 = 0x5220 + 1

    static func name(_ layer: Int) -> String { "Layer \(layer)" }

    /// One key per layer at (0,0).
    static func layout(_ codes: [UInt16], customKeycodes: [CustomKeycode] = []) -> VialLayout {
        VialLayout(uid: "u", name: "", firmware: "", rows: 1, cols: 1,
                   keymap: codes.map { [[$0]] }, customKeycodes: customKeycodes, kle: Data("[]".utf8))
    }

    @Test func transparentFallsToLowerLayer() {
        let l = Self.layout([Self.keyQ, Self.trns])
        #expect(LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
            == ResolvedKey(face: .text("Q"), caption: nil, dimmed: true, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil))
    }

    @Test func opaqueKeyNotDimmed() {
        let l = Self.layout([Self.keyQ, Self.trns])
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0, layerName: Self.name)
            == ResolvedKey(face: .text("Q"), caption: nil, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil))
    }

    @Test func twoTransparentLayersFallToZero() {
        let l = Self.layout([Self.keyQ, Self.trns, Self.trns])
        let r = LayerResolver.resolve(layout: l, layer: 2, row: 0, col: 0, layerName: Self.name)
        #expect(r.text == "Q" && r.dimmed)
    }

    @Test func allTransparentIsEmpty() {
        let l = Self.layout([Self.trns, Self.trns])
        #expect(LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
            == ResolvedKey(face: .text(""), caption: nil, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil))
    }

    @Test func layerKeyTints() {
        let l = Self.layout([Self.mo1, Self.keyQ])
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0, layerName: Self.name).tintLayer == 1)
    }

    @Test func layerKeyCaptionUsesLayerName() {
        let l = Self.layout([0x5261, Self.keyQ])
        let named = LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0) { $0 == 1 ? "Nav" : "x" }
        #expect(named.caption == "Nav")
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0, layerName: Self.name).caption == "Layer 1")
        let lt = Self.layout([0x412C, Self.keyQ])
        #expect(LayerResolver.resolve(layout: lt, layer: 0, row: 0, col: 0) { _ in "Nav" }.caption == "Nav")
    }

    @Test func momentaryKeyHasNoCaption() {
        let l = Self.layout([Self.mo1, Self.keyQ])
        let r = LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0) { $0 == 1 ? "Nav" : "x" }
        #expect(r.caption == nil && r.tintLayer == 1)
    }

    @Test(arguments: [0x5201, 0x5241, 0x5261, 0x5281, 0x52C1] as [UInt16])
    func nonMomentaryLayerKeysKeepLayerName(code: UInt16) {
        let l = Self.layout([code, Self.keyQ])
        let r = LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0) { $0 == 1 ? "Nav" : "x" }
        #expect(r.caption == "Nav" && r.tintLayer == 1)
    }

    @Test func modTapCaptionStaysHoldModifier() {
        let l = Self.layout([0x2104])
        let r = LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0) { _ in "Nav" }
        #expect(r.caption == KeycodeLegends.legend(for: 0x2104, custom: []).caption && r.caption != "Nav")
    }

    @Test func layerKeyTintEqualsTarget() {
        let l = Self.layout([0x412C, Self.mo1, Self.keyQ])
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0, layerName: Self.name).tintLayer == 1)
    }

    @Test func renameLeavesUnrelatedKeysEqual() {
        let l = Self.layout([Self.mo1, Self.keyQ])
        let before = LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0, layerName: Self.name)
        let after = LayerResolver.resolve(layout: l, layer: 0, row: 0, col: 0) { $0 == 2 ? "Fn" : "Layer \($0)" }
        #expect(before == after)
    }

    @Test func iconSymbolsExist() {
        let icons: [KeyIcon] = [.shift, .control, .option, .command, .capsLock, .backspace, .enter, .tab,
            .escape, .space, .arrowUp, .arrowDown, .arrowLeft, .arrowRight,
            .playPause, .next, .previous, .stop, .volumeUp, .volumeDown, .mute, .brightnessUp, .brightnessDown,
            .eject, .printScreen, .power, .mouse]
        for icon in icons {
            let name = KeyIconSymbol.name(for: icon)
            #expect(name.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) } != nil, "\(icon)")
        }
        #expect(KeyIconSymbol.name(for: .bluetooth) == nil)
    }

    @Test func specialIconSymbolsExist() {
        let icons: [KeyIcon] = [.debug, .make, .autoShift, .combo, .record, .stopCircle, .playCircle,
            .capsWord, .repeatKey, .layerLock, .keyLock, .tapDance, .pin, .layerMods]
        for icon in icons {
            let name = KeyIconSymbol.name(for: icon)
            #expect(name.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) } != nil, "\(icon)")
        }
    }

    @Test func lmKeepsModifierCaption() {
        let lm = Self.layout([0x5042, Self.keyQ])
        #expect(LayerResolver.resolve(layout: lm, layer: 0, row: 0, col: 0) { _ in "Nav" }.caption == "⇧")
        let pdf = Self.layout([0x52E2, Self.keyQ])
        #expect(LayerResolver.resolve(layout: pdf, layer: 0, row: 0, col: 0) { _ in "Nav" }.caption == "Nav")
    }

    @Test func profileDotIgnoresLayer() {
        let custom = ["BT0", "BT1"].map { CustomKeycode(name: $0, title: $0, shortName: $0) }
        let l = Self.layout([0x7E01, 0x7E01, 0x7E01, 0x7E01], customKeycodes: custom)
        for layer in [0, 3] {
            #expect(LayerResolver.resolve(layout: l, layer: layer, row: 0, col: 0, layerName: Self.name).badge == .red)
        }
    }

    @Test func outOfRangeIsEmpty() {
        let l = Self.layout([Self.keyQ])
        let empty = ResolvedKey(face: .text(""), caption: nil, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil)
        #expect(LayerResolver.resolve(layout: l, layer: 5, row: 0, col: 0, layerName: Self.name) == empty)
        #expect(LayerResolver.resolve(layout: l, layer: -1, row: 0, col: 0, layerName: Self.name) == empty)
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 3, col: 0, layerName: Self.name) == empty)
        #expect(LayerResolver.resolve(layout: l, layer: 0, row: 0, col: -2, layerName: Self.name) == empty)
    }

    @Test func ownAssignmentHasOwnLayer() {
        let l = Self.layout([Self.keyQ, Self.keyQ])
        let r = LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
        #expect(r.ownLayer == 1 && r.dimmed == false && r.tintLayer == nil)
    }

    @Test func transparentHasNoOwnLayer() {
        let l = Self.layout([Self.keyQ, Self.trns])
        let r = LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
        #expect(r.dimmed && r.ownLayer == nil)
    }

    @Test func transparentHasNoTint() {
        let l = Self.layout([Self.keyQ, Self.trns])
        let r = LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
        #expect(r.tintLayer == nil && r.ownLayer == nil && r.dimmed)
    }

    @Test func layerKeyKeepsTargetTint() {
        let mo2: UInt16 = 0x5220 + 2
        let l = Self.layout([Self.keyQ, mo2])
        let r = LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
        #expect(r.tintLayer == 2 && r.ownLayer == 1 && r.dimmed == false)
    }

    @Test func destructiveKeyResolvesFlagged() {
        let l = Self.layout([Self.keyQ, 0x7C00])
        let r = LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
        #expect(r.isDestructive)
    }

    @Test func destructiveFlagSurvivesFallThrough() {
        let l = Self.layout([0x7C03, Self.trns])
        let r = LayerResolver.resolve(layout: l, layer: 1, row: 0, col: 0, layerName: Self.name)
        #expect(r.dimmed && r.isDestructive)
    }

    @Test func isDestructiveTakesPartInEquality() {
        let base = ResolvedKey(face: .text("Q"), caption: nil, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil)
        var flagged = base
        flagged.isDestructive = true
        #expect(base != flagged)
    }

    @Test func paletteWrapsModuloTen() {
        #expect(LayerPalette.color(for: 3) == LayerPalette.color(for: 13))
        #expect(LayerPalette.color(for: 0) != LayerPalette.color(for: 1))
    }
}
