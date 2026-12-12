import Foundation

/// Data-driven legends for keycodes in `KeycodeLegends.Range.special` (`0x5000-0x7FFF`) that no earlier resolver claims.
enum LegendTable {
    /// A keycode range and the legend builder for its codes; the builder receives the code.
    struct Row {
        let range: ClosedRange<UInt16>
        let make: (UInt16) -> Legend
    }

    /// `LM(layer, mods)` keycodes: layer in bits 5-8, modifiers in bits 0-4.
    static let lmRange: ClosedRange<UInt16> = 0x5000...0x51FF

    static let rows: [Row] = specialRows + magicRows + lightingRows + toolRows + dynamicRows

    /// Dynamic families: tap dance `TD(n)`, persistent default layer `PDF(n)`, layer with modifiers `LM(layer, mods)`.
    private static let dynamicRows: [Row] = [
        Row(range: 0x5700...0x57FF) { code in
            let n = Int(code - 0x5700)
            return Legend(face: .icon(.tapDance), caption: n < 10 ? "TD\(n)" : "\(n)")
        },
        Row(range: 0x52E0...0x52FF) { code in
            Legend(face: .icon(.pin), targetLayer: Int(code - 0x52E0), layerOp: .df)
        },
        Row(range: lmRange) { code in
            Legend(face: .icon(.layerMods), caption: KeycodeTables.modifiers(code & 0x1F),
                   targetLayer: Int((code - 0x5000) >> 5), layerOp: .lm)
        },
    ]

    /// QMK special keycodes `0x7C02-0x7C7B` (debug, make, space cadet, combo, macro record, lock and repeat keys).
    private static let toolRows: [Row] = [
        single(0x7C02, Legend(face: .icon(.debug), caption: "Dbg")),
        single(0x7C14, Legend(face: .icon(.make), caption: "Make")),
        single(0x7C15, Legend(face: .icon(.autoShift), caption: "Auto")),
        single(0x7C16, Legend(face: .icon(.escape), caption: "`")),
        single(0x7C18, Legend(face: .text("("), caption: "⌃")),
        single(0x7C19, Legend(face: .text(")"), caption: "R⌃")),
        single(0x7C1A, Legend(face: .text("("), caption: "⇧")),
        single(0x7C1B, Legend(face: .text(")"), caption: "R⇧")),
        single(0x7C1C, Legend(face: .text("("), caption: "⌥")),
        single(0x7C1D, Legend(face: .text(")"), caption: "R⌥")),
        single(0x7C1E, Legend(face: .icon(.enter), caption: "R⇧")),
        single(0x7C52, Legend(face: .icon(.combo), caption: "Cmb")),
        single(0x7C53, Legend(face: .icon(.record), caption: "1")),
        single(0x7C54, Legend(face: .icon(.record), caption: "2")),
        single(0x7C55, Legend(face: .icon(.stopCircle), caption: "Stop")),
        single(0x7C56, Legend(face: .icon(.playCircle), caption: "1")),
        single(0x7C57, Legend(face: .icon(.playCircle), caption: "2")),
        single(0x7C59, Legend(face: .icon(.keyLock), caption: "Key")),
        single(0x7C73, Legend(face: .icon(.capsWord), caption: "Cap")),
        single(0x7C79, Legend(face: .icon(.repeatKey), caption: "Rpt")),
        single(0x7C7A, Legend(face: .icon(.repeatKey), caption: "Alt")),
        single(0x7C7B, Legend(face: .icon(.layerLock), caption: "Lyr")),
    ]

    /// A row claiming one code.
    private static func single(_ code: UInt16, _ legend: Legend) -> Row {
        Row(range: code...code) { _ in legend }
    }

    private static let specialRows: [Row] = [
        Row(range: 0x7C00...0x7C00) { _ in Legend(face: .text("Boot"), isDestructive: true) },
        Row(range: 0x7C03...0x7C03) { _ in Legend(face: .text("EEPR"), isDestructive: true) },
    ]

    /// Magic keycodes `0x7000-0x7022` in QMK order: one face per family, one caption per consecutive code.
    private static let magicRows: [Row] =
        family(base: 0x7000, face: "⌃⇪", captions: ["⇄", "Undo", "Tog"]) +
        family(base: 0x7003, face: "Cap", captions: ["Off", "On"]) +
        family(base: 0x7005, face: "L⌥⌘", captions: ["⇄", "Undo"]) +
        family(base: 0x7007, face: "⌥⌘", captions: ["R⇄", "R↶"]) +
        family(base: 0x7009, face: "⌘", captions: ["On", "Off", "Tog"]) +
        family(base: 0x700C, face: "`⎋", captions: ["⇄", "Undo"]) +
        family(base: 0x700E, face: "\\⌫", captions: ["⇄", "Undo", "Tog"]) +
        family(base: 0x7011, face: "NKR", captions: ["On", "Off", "Tog"]) +
        family(base: 0x7014, face: "⌥⌘", captions: ["⇄", "Undo", "Tog"]) +
        family(base: 0x7017, face: "L⌃⌘", captions: ["⇄", "Undo"]) +
        family(base: 0x7019, face: "R⌃⌘", captions: ["⇄", "Undo"]) +
        family(base: 0x701B, face: "⌃⌘", captions: ["⇄", "Undo", "Tog"]) +
        family(base: 0x701E, face: "Hand", captions: ["L", "R"]) +
        family(base: 0x7020, face: "⎋⇪", captions: ["⇄", "Undo", "Tog"])

    /// Lighting keycodes `0x7800-0x784C`: face is the light, caption the action.
    private static let lightingRows: [Row] =
        family(base: 0x7800, face: "BL", captions: ["On", "Off", "Tog", "-", "+", "Step", "Brth"]) +
        family(base: 0x7820, face: "RGB", captions: ["Tog", "Next", "Prev", "H+", "H-", "S+", "S-", "V+", "V-", "Sp+", "Sp-"]) +
        family(base: 0x782B, face: "RGB", captions: ["Pln", "Brth", "Rain", "Swrl", "Snak", "Knit", "Xms", "Grad", "Test"]) +
        family(base: 0x7840, face: "RM", captions: ["On", "Off", "Tog", "Next", "Prev", "H+", "H-", "S+", "S-", "V+", "V-", "Sp+", "Sp-"])

    /// One row per caption at consecutive codes from `base`, all sharing `face`.
    private static func family(base: UInt16, face: String, captions: [String]) -> [Row] {
        captions.enumerated().map { offset, caption in
            let code = base + UInt16(offset)
            return Row(range: code...code) { _ in Legend(face: .text(face), caption: caption) }
        }
    }

    /// Legend of the first row whose range contains `code`, or nil when no row claims it.
    static func legend(for code: UInt16) -> Legend? {
        rows.first { $0.range.contains(code) }.map { $0.make(code) }
    }
}
