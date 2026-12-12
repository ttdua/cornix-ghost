import Testing
@testable import CornixGhost

/// Golden legends for the 22 QMK special keycodes of `0x7C02-0x7C7B`, taken from the spec.
@Suite struct SpecialLegendTests {
    static let golden: [(code: UInt16, face: Legend.Face, caption: String?)] = [
        (0x7C02, .icon(.debug), "Dbg"),
        (0x7C14, .icon(.make), "Make"),
        (0x7C15, .icon(.autoShift), "Auto"),
        (0x7C16, .icon(.escape), "`"),
        (0x7C18, .text("("), "⌃"),
        (0x7C19, .text(")"), "R⌃"),
        (0x7C1A, .text("("), "⇧"),
        (0x7C1B, .text(")"), "R⇧"),
        (0x7C1C, .text("("), "⌥"),
        (0x7C1D, .text(")"), "R⌥"),
        (0x7C1E, .icon(.enter), "R⇧"),
        (0x7C52, .icon(.combo), "Cmb"),
        (0x7C53, .icon(.record), "1"),
        (0x7C54, .icon(.record), "2"),
        (0x7C55, .icon(.stopCircle), "Stop"),
        (0x7C56, .icon(.playCircle), "1"),
        (0x7C57, .icon(.playCircle), "2"),
        (0x7C59, .icon(.keyLock), "Key"),
        (0x7C73, .icon(.capsWord), "CapW"),
        (0x7C79, .icon(.repeatKey), "Rpt"),
        (0x7C7A, .icon(.repeatKey), "Alt"),
        (0x7C7B, .icon(.layerLock), "Lyr"),
    ]

    @Test func golden() {
        for entry in Self.golden {
            let legend = KeycodeLegends.legend(for: entry.code, custom: [])
            let hex = "0x" + String(entry.code, radix: 16, uppercase: true)
            #expect(!legend.isFallback, "\(hex) is a fallback")
            #expect(!legend.isDestructive, "\(hex) is destructive")
            #expect(legend == Legend(face: entry.face, caption: entry.caption), "\(hex)")
        }
    }

    @Test func existingSpecialsUnchanged() {
        #expect(KeycodeLegends.legend(for: 0x7C00, custom: []) == Legend(face: .text("Boot"), isDestructive: true))
        #expect(KeycodeLegends.legend(for: 0x7C03, custom: []) == Legend(face: .text("EEPR"), isDestructive: true))
    }
}
