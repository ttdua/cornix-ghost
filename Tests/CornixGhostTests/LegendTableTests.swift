import Testing
@testable import CornixGhost

@Suite struct LegendTableTests {
    private func fixtureCustoms() throws -> [CustomKeycode] {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid).customKeycodes
    }

    @Test func rowGivesLegend() {
        let row = LegendTable.rows[0]
        let legend = LegendTable.legend(for: row.range.lowerBound)
        #expect(legend == row.make(row.range.lowerBound))
        #expect(legend?.isFallback == false)
    }

    @Test func bootAndEepromAreRows() {
        #expect(LegendTable.legend(for: 0x7C00) == Legend(face: .text("Boot"), isDestructive: true))
        #expect(LegendTable.legend(for: 0x7C03) == Legend(face: .text("EEPR"), isDestructive: true))
    }

    @Test func bootAndEepromUnchangedThroughKeycodeLegends() {
        #expect(KeycodeLegends.legend(for: 0x7C00, custom: []) == Legend(face: .text("Boot"), isDestructive: true))
        #expect(KeycodeLegends.legend(for: 0x7C03, custom: []) == Legend(face: .text("EEPR"), isDestructive: true))
        #expect(!KeycodeLegends.legend(for: 0x7C00, custom: []).isFallback)
        #expect(!KeycodeLegends.legend(for: 0x7C03, custom: []).isFallback)
    }

    @Test func noRowFallsBackToHex() throws {
        #expect(LegendTable.legend(for: 0x7F00) == nil)
        #expect(KeycodeLegends.legend(for: 0x7F00, custom: []) == Legend(face: .text("0x7F00"), isFallback: true))
    }

    @Test func macroAndCustomNotShadowed() throws {
        let customs = try fixtureCustoms()
        #expect(KeycodeLegends.legend(for: 0x7700, custom: customs) == Legend(face: .icon(.macro), caption: "0"))
        let first = KeycodeLegends.legend(for: 0x7E00, custom: customs)
        #expect(first.face == .icon(.bluetooth) && first.badge == .green)
        #expect(KeycodeLegends.legend(for: 0x7E08, custom: customs) == Legend(face: .text("0x7E08"), isFallback: true))
        #expect(LegendTable.legend(for: 0x7700) == nil)
        #expect(LegendTable.legend(for: 0x7E08) == nil)
    }

    @Test func tableDoesNotClaimLayerKeyRange() {
        #expect(LegendTable.legend(for: 0x52A0) == nil)
    }

    @Test func rowsDoNotOverlap() {
        let rows = LegendTable.rows
        for (i, a) in rows.enumerated() {
            for b in rows[(i + 1)...] {
                #expect(!a.range.overlaps(b.range), "\(a.range) overlaps \(b.range)")
            }
        }
    }

    @Test func noTableTextContainsWin() {
        for code in UInt16(0x7000)...UInt16(0x7FFF) {
            guard let legend = LegendTable.legend(for: code) else { continue }
            #expect(!legend.text.contains("Win"), "code \(code)")
            #expect(!(legend.caption ?? "").contains("Win"), "code \(code)")
        }
    }
}
