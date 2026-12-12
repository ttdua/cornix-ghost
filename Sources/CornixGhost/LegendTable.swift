import Foundation

/// Data-driven legends for QMK special keycodes in `0x7000-0x7FFF` that `KeycodeLegends` does not resolve itself.
enum LegendTable {
    /// A keycode range and the legend builder for its codes; the builder receives the code.
    struct Row {
        let range: ClosedRange<UInt16>
        let make: (UInt16) -> Legend
    }

    static let rows: [Row] = specialRows + magicRows + lightingRows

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
