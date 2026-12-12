import Testing
@testable import CornixGhost

@Suite struct DynamicLegendTests {
    private static func name(_ layer: Int) -> String { layer == 2 ? "Nav" : "Layer \(layer)" }

    @Test func tapDanceSlots() {
        #expect(KeycodeLegends.legend(for: 0x5700, custom: []) == Legend(face: .icon(.tapDance), caption: "TD0"))
        #expect(KeycodeLegends.legend(for: 0x5709, custom: []) == Legend(face: .icon(.tapDance), caption: "TD9"))
        #expect(KeycodeLegends.legend(for: 0x570A, custom: []) == Legend(face: .icon(.tapDance), caption: "10"))
        #expect(KeycodeLegends.legend(for: 0x5763, custom: []) == Legend(face: .icon(.tapDance), caption: "99"))
        #expect(KeycodeLegends.legend(for: 0x5764, custom: []) == Legend(face: .icon(.tapDance), caption: "100"))
        #expect(KeycodeLegends.legend(for: 0x57FF, custom: []) == Legend(face: .icon(.tapDance), caption: "255"))
    }

    @Test func persistentDefaultLayer() {
        #expect(LegendTable.legend(for: 0x52E2) == Legend(face: .icon(.pin), targetLayer: 2, layerOp: .df))
        let layout = LayerResolverTests.layout([0x52E2])
        #expect(LayerResolver.resolve(layout: layout, layer: 0, row: 0, col: 0, layerName: Self.name).caption == "Nav")
    }

    @Test func layerMods() {
        #expect(LegendTable.legend(for: 0x5042) == Legend(face: .icon(.layerMods), caption: "⇧", targetLayer: 2, layerOp: .lm))
        #expect(LegendTable.legend(for: 0x5031) == Legend(face: .icon(.layerMods), caption: "R⌃", targetLayer: 1, layerOp: .lm))
        #expect(LegendTable.legend(for: 0x5060) == Legend(face: .icon(.layerMods), targetLayer: 3, layerOp: .lm))
        let layout = LayerResolverTests.layout([0x5042])
        #expect(LayerResolver.resolve(layout: layout, layer: 0, row: 0, col: 0, layerName: Self.name).caption == "⇧")
    }

    @Test func gateWidened() {
        for code: UInt16 in [0x5700, 0x52E0, 0x5000] {
            #expect(LegendTable.legend(for: code) != nil, "code \(code)")
        }
        for code: UInt16 in [0x5300, 0x5800] {
            #expect(KeycodeLegends.legend(for: code, custom: []).isFallback, "code \(code)")
        }
        #expect(KeycodeLegends.legend(for: 0x5221, custom: []) == Legend(face: .text(""), targetLayer: 1, layerOp: .mo))
        #expect(KeycodeLegends.legend(for: 0x52A2, custom: []) == Legend(face: .icon(.shift)))
        #expect(KeycodeLegends.legend(for: 0x52B2, custom: []) == Legend(face: .icon(.shift), caption: "R"))
        #expect(KeycodeLegends.legend(for: 0x52A0, custom: []).isFallback)
    }

    @Test func rowsClaimNoEarlierResolverRange() {
        let earlier: [ClosedRange<UInt16>] = [0x0000...0x4FFF, KeycodeLegends.Range.layerKeys,
                                              KeycodeLegends.Range.macro, KeycodeLegends.Range.kb]
        for row in LegendTable.rows {
            for range in earlier {
                #expect(!row.range.overlaps(range), "\(row.range) overlaps \(range)")
            }
        }
    }

    @Test func rangeBoundaries() {
        // LM layer 15, all five modifiers.
        #expect(LegendTable.legend(for: 0x51FF) == Legend(face: .icon(.layerMods), caption: "R⇧⌃⌥⌘", targetLayer: 15, layerOp: .lm))
        // PDF layer 31 is the last row; 0x5300 is past it.
        #expect(LegendTable.legend(for: 0x52FF) == Legend(face: .icon(.pin), targetLayer: 31, layerOp: .df))
        #expect(KeycodeLegends.legend(for: 0x5300, custom: []).isFallback)
        // Layer keys keep their own resolver at both ends: 0x5200 is TO(0), 0x52DF is TT(31).
        #expect(LegendTable.legend(for: 0x5200) == nil && LegendTable.legend(for: 0x52DF) == nil)
        #expect(KeycodeLegends.legend(for: 0x5200, custom: []) == Legend(face: .text("To"), targetLayer: 0, layerOp: .to))
        #expect(KeycodeLegends.legend(for: 0x52DF, custom: []) == Legend(face: .text("Tap"), targetLayer: 31, layerOp: .tt))
    }

    @Test func everyCodeHasAtMostOneRow() {
        for code in UInt16(0x5000)...UInt16(0x7FFF) {
            let hits = LegendTable.rows.filter { $0.range.contains(code) }.count
            #expect(hits <= 1, "code \(code) matched by \(hits) rows")
        }
    }
}
