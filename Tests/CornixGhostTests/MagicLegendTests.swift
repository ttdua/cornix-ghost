import Testing
@testable import CornixGhost

/// Golden legends for QMK magic keycodes `0x7000-0x7022`, in QMK order, taken from the spec.
@Suite struct MagicLegendTests {
    static let golden: [(code: UInt16, face: String, caption: String)] = [
        (0x7000, "⌃⇪", "⇄"), (0x7001, "⌃⇪", "Undo"), (0x7002, "⌃⇪", "Tog"),
        (0x7003, "Cap", "Off"), (0x7004, "Cap", "On"),
        (0x7005, "L⌥⌘", "⇄"), (0x7006, "L⌥⌘", "Undo"),
        (0x7007, "⌥⌘", "R⇄"), (0x7008, "⌥⌘", "R↶"),
        (0x7009, "⌘", "On"), (0x700A, "⌘", "Off"), (0x700B, "⌘", "Tog"),
        (0x700C, "`⎋", "⇄"), (0x700D, "`⎋", "Undo"),
        (0x700E, "\\⌫", "⇄"), (0x700F, "\\⌫", "Undo"), (0x7010, "\\⌫", "Tog"),
        (0x7011, "NKR", "On"), (0x7012, "NKR", "Off"), (0x7013, "NKR", "Tog"),
        (0x7014, "⌥⌘", "⇄"), (0x7015, "⌥⌘", "Undo"), (0x7016, "⌥⌘", "Tog"),
        (0x7017, "L⌃⌘", "⇄"), (0x7018, "L⌃⌘", "Undo"),
        (0x7019, "R⌃⌘", "⇄"), (0x701A, "R⌃⌘", "Undo"),
        (0x701B, "⌃⌘", "⇄"), (0x701C, "⌃⌘", "Undo"), (0x701D, "⌃⌘", "Tog"),
        (0x701E, "Hand", "L"), (0x701F, "Hand", "R"),
        (0x7020, "⎋⇪", "⇄"), (0x7021, "⎋⇪", "Undo"), (0x7022, "⎋⇪", "Tog"),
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
