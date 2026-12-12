import Testing
@testable import CornixGhost

/// Golden legends for QMK magic keycodes `0x7000-0x7022`, in QMK order, taken from the spec.
@Suite struct MagicLegendTests {
    static let golden: [(code: UInt16, face: String, caption: String)] = [
        (0x7000, "⌃⇪", "Swap"), (0x7001, "⌃⇪", "Undo"), (0x7002, "⌃⇪", "Tog"),
        (0x7003, "CapC", "Off"), (0x7004, "CapC", "On"),
        (0x7005, "L⌥⌘", "Swap"), (0x7006, "L⌥⌘", "Undo"),
        (0x7007, "R⌥⌘", "Swap"), (0x7008, "R⌥⌘", "Undo"),
        (0x7009, "⌘", "On"), (0x700A, "⌘", "Off"), (0x700B, "⌘", "Tog"),
        (0x700C, "`⎋", "Swap"), (0x700D, "`⎋", "Undo"),
        (0x700E, "\\⌫", "Swap"), (0x700F, "\\⌫", "Undo"), (0x7010, "\\⌫", "Tog"),
        (0x7011, "NKRO", "On"), (0x7012, "NKRO", "Off"), (0x7013, "NKRO", "Tog"),
        (0x7014, "⌥⌘", "Swap"), (0x7015, "⌥⌘", "Undo"), (0x7016, "⌥⌘", "Tog"),
        (0x7017, "L⌃⌘", "Swap"), (0x7018, "L⌃⌘", "Undo"),
        (0x7019, "R⌃⌘", "Swap"), (0x701A, "R⌃⌘", "Undo"),
        (0x701B, "⌃⌘", "Swap"), (0x701C, "⌃⌘", "Undo"), (0x701D, "⌃⌘", "Tog"),
        (0x701E, "Hand", "L"), (0x701F, "Hand", "R"),
        (0x7020, "⎋⇪", "Swap"), (0x7021, "⎋⇪", "Undo"), (0x7022, "⎋⇪", "Tog"),
    ]

    @Test func allThirtyFive() {
        #expect(Self.golden.count == 35)
        let magic = LegendTable.rows.reduce(0) { $0 + ($1.range.overlaps(0x7000...0x7022) ? $1.range.count : 0) }
        #expect(magic == 35)
    }

    @Test func golden() {
        for entry in Self.golden {
            let legend = KeycodeLegends.legend(for: entry.code, custom: [])
            #expect(!legend.isFallback, "0x\(String(entry.code, radix: 16)) is a fallback")
            #expect(!legend.isDestructive, "0x\(String(entry.code, radix: 16)) is destructive")
            #expect(legend == Legend(face: .text(entry.face), caption: entry.caption),
                    "0x\(String(entry.code, radix: 16))")
        }
    }

    @Test func afterRangeIsFallback() {
        let legend = KeycodeLegends.legend(for: 0x7023, custom: [])
        #expect(legend.isFallback)
        #expect(legend == Legend(face: .text("0x7023"), isFallback: true))
    }
}
