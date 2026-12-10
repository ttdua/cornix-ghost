/// Static legend tables for the QMK v6 basic keycode range (`0x0000–0x00FF`) and modifier symbols.
enum KeycodeTables {
    /// Legend for a basic keycode, or nil when it has no entry (`KC_NO` and `KC_TRNS` are handled by the caller).
    static func basic(_ code: UInt16) -> String? { basicKeys[code] }

    /// Modifier symbols for the 5-bit mod field (`0x01` ctrl, `0x02` shift, `0x04` alt, `0x08` gui).
    /// `0x10` (right hand) prefixes one `R` to the whole group. Nil when no modifier bit is set.
    static func modifiers(_ mods: UInt16) -> String? {
        let pairs: [(UInt16, String)] = [(0x01, "⌃"), (0x04, "⌥"), (0x02, "⇧"), (0x08, "⌘")]
        let symbols = pairs.filter { mods & $0.0 != 0 }.map(\.1).joined()
        guard !symbols.isEmpty else { return nil }
        return (mods & 0x10 != 0 ? "R" : "") + symbols
    }

    private static let basicKeys: [UInt16: String] = {
        var table: [UInt16: String] = [:]
        for (offset, letter) in "ABCDEFGHIJKLMNOPQRSTUVWXYZ".enumerated() { table[0x04 + UInt16(offset)] = String(letter) }
        for (offset, digit) in "1234567890".enumerated() { table[0x1E + UInt16(offset)] = String(digit) }
        for number in 1...12 { table[0x39 + UInt16(number)] = "F\(number)" }
        for number in 13...24 { table[0x68 + UInt16(number - 13)] = "F\(number)" }
        for (code, text) in punctuation + navigation + keypad + modifierKeys + systemAndMedia { table[code] = text }
        return table
    }()

    private static let punctuation: [(UInt16, String)] = [
        (0x28, "↩"), (0x29, "Esc"), (0x2A, "⌫"), (0x2B, "⇥"), (0x2C, "␣"),
        (0x2D, "-"), (0x2E, "="), (0x2F, "["), (0x30, "]"), (0x31, "\\"), (0x32, "#"),
        (0x33, ";"), (0x34, "'"), (0x35, "`"), (0x36, ","), (0x37, "."), (0x38, "/"),
        (0x39, "⇪"), (0x64, "\\"), (0x65, "Menu"),
    ]

    private static let navigation: [(UInt16, String)] = [
        (0x46, "PrtSc"), (0x47, "ScrLk"), (0x48, "Pause"), (0x49, "Ins"), (0x4A, "Home"),
        (0x4B, "PgUp"), (0x4C, "⌦"), (0x4D, "End"), (0x4E, "PgDn"),
        (0x4F, "→"), (0x50, "←"), (0x51, "↓"), (0x52, "↑"),
    ]

    private static let keypad: [(UInt16, String)] = [
        (0x53, "NumLk"), (0x54, "P/"), (0x55, "P*"), (0x56, "P-"), (0x57, "P+"), (0x58, "P↩"),
        (0x59, "P1"), (0x5A, "P2"), (0x5B, "P3"), (0x5C, "P4"), (0x5D, "P5"),
        (0x5E, "P6"), (0x5F, "P7"), (0x60, "P8"), (0x61, "P9"), (0x62, "P0"), (0x63, "P."),
    ]

    private static let modifierKeys: [(UInt16, String)] = [
        (0xE0, "⌃"), (0xE1, "⇧"), (0xE2, "⌥"), (0xE3, "⌘"),
        (0xE4, "R⌃"), (0xE5, "R⇧"), (0xE6, "R⌥"), (0xE7, "R⌘"),
    ]

    private static let systemAndMedia: [(UInt16, String)] = [
        (0xA5, "Power"), (0xA6, "Sleep"), (0xA7, "Wake"),
        (0xA8, "Mute"), (0xA9, "Vol+"), (0xAA, "Vol-"), (0xAB, "Next"), (0xAC, "Prev"),
        (0xAD, "Stop"), (0xAE, "Play"), (0xAF, "Select"), (0xB0, "Eject"), (0xB1, "Mail"),
        (0xB2, "Calc"), (0xB3, "PC"), (0xB4, "Search"), (0xB5, "WWW"), (0xB6, "Back"),
        (0xB7, "Fwd"), (0xB8, "WWW Stop"), (0xB9, "Refresh"), (0xBA, "Fav"),
        (0xBB, "FFwd"), (0xBC, "Rew"), (0xBD, "Bri+"), (0xBE, "Bri-"),
    ]
}
