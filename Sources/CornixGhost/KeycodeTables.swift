/// Static legend tables for the QMK v6 basic keycode range (`0x0000–0x00FF`) and modifier symbols.
enum KeycodeTables {
    /// Legend for a basic keycode, or nil when it has no entry (`KC_NO` and `KC_TRNS` are handled by the caller).
    static func basic(_ code: UInt16) -> String? { basicKeys[code] }

    /// Shifted character of a basic key on a US ANSI layout, or nil when Shift gives no distinct symbol.
    static func shifted(_ code: UInt16) -> String? { shiftedKeys[code] }

    /// Icon of a basic key that is drawn as a glyph when it stands alone.
    static func icon(_ code: UInt16) -> KeyIcon? { iconKeys[code] }

    /// Caption of a mouse key (`0xCD–0xDF`), or nil outside that range.
    static func mouseCaption(_ code: UInt16) -> String? { mouseCaptions[code] }

    private static let mouseCaptions: [UInt16: String] = {
        var table: [UInt16: String] = [:]
        let arrows = ["↑", "↓", "←", "→"]
        for (offset, arrow) in arrows.enumerated() {
            table[0xCD + UInt16(offset)] = arrow
            table[0xD9 + UInt16(offset)] = arrow
        }
        for number in 1...8 { table[0xD0 + UInt16(number)] = String(number) }
        for level in 0...2 { table[0xDD + UInt16(level)] = "Acl\(level)" }
        return table
    }()

    /// Modifier symbols for the 5-bit mod field (`0x01` ctrl, `0x02` shift, `0x04` alt, `0x08` gui).
    /// `0x10` (right hand) prefixes one `R` to the whole group. Nil when no modifier bit is set.
    static func modifiers(_ mods: UInt16) -> String? {
        let pairs: [(UInt16, String)] = [(0x02, "⇧"), (0x01, "⌃"), (0x04, "⌥"), (0x08, "⌘")]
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
        for number in 1...9 {
            table[0x86 + UInt16(number)] = "Int\(number)"
            table[0x8F + UInt16(number)] = "Lang\(number)"
        }
        for (code, text) in punctuation + navigation + keypad + application + modifierKeys + systemAndMedia + mouse {
            table[code] = text
        }
        return table
    }()

    private static let punctuation: [(UInt16, String)] = [
        (0x28, "↩"), (0x29, "Esc"), (0x2A, "⌫"), (0x2B, "⇥"), (0x2C, "␣"),
        (0x2D, "-"), (0x2E, "="), (0x2F, "["), (0x30, "]"), (0x31, "\\"), (0x32, "#"),
        (0x33, ";"), (0x34, "'"), (0x35, "`"), (0x36, ","), (0x37, "."), (0x38, "/"),
        (0x39, "⇪"), (0x64, "\\"),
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
        (0x67, "P="), (0x85, "P,"), (0x86, "P="),
    ]

    /// Application, editing and locking keys (`0x65–0x66`, `0x74–0x84`, `0x99–0xA4`).
    private static let application: [(UInt16, String)] = [
        (0x65, "App"), (0x66, "Power"), (0x74, "Exec"), (0x75, "Help"), (0x76, "Menu"), (0x77, "Select"),
        (0x78, "Stop"), (0x79, "Again"), (0x7A, "Undo"), (0x7B, "Cut"), (0x7C, "Copy"), (0x7D, "Paste"),
        (0x7E, "Find"), (0x7F, "Mute"), (0x80, "Vol+"), (0x81, "Vol-"),
        (0x82, "LCaps"), (0x83, "LNum"), (0x84, "LScrl"),
        (0x99, "AltErase"), (0x9A, "SysReq"), (0x9B, "Cancel"), (0x9C, "Clear"), (0x9D, "Prior"),
        (0x9E, "Return"), (0x9F, "Sep"), (0xA0, "Out"), (0xA1, "Oper"), (0xA2, "ClrAgn"),
        (0xA3, "CrSel"), (0xA4, "ExSel"),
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
        (0xBF, "CPanel"), (0xC0, "Assist"), (0xC1, "MCtl"), (0xC2, "LPad"),
    ]

    /// Mouse keys (`0xCD–0xDF`): cursor, buttons 1–8, wheel and acceleration.
    private static let mouse: [(UInt16, String)] = [
        (0xCD, "Ms↑"), (0xCE, "Ms↓"), (0xCF, "Ms←"), (0xD0, "Ms→"),
        (0xD1, "Btn1"), (0xD2, "Btn2"), (0xD3, "Btn3"), (0xD4, "Btn4"),
        (0xD5, "Btn5"), (0xD6, "Btn6"), (0xD7, "Btn7"), (0xD8, "Btn8"),
        (0xD9, "Wh↑"), (0xDA, "Wh↓"), (0xDB, "Wh←"), (0xDC, "Wh→"),
        (0xDD, "Acl0"), (0xDE, "Acl1"), (0xDF, "Acl2"),
    ]

    private static let shiftedKeys: [UInt16: String] = {
        var table: [UInt16: String] = [:]
        for (offset, symbol) in "!@#$%^&*()".enumerated() { table[0x1E + UInt16(offset)] = String(symbol) }
        let others: [(UInt16, String)] = [
            (0x2D, "_"), (0x2E, "+"), (0x2F, "{"), (0x30, "}"), (0x31, "|"), (0x32, "~"),
            (0x33, ":"), (0x34, "\""), (0x35, "~"), (0x36, "<"), (0x37, ">"), (0x38, "?"), (0x64, "|"),
        ]
        for (code, symbol) in others { table[code] = symbol }
        return table
    }()

    private static let iconKeys: [UInt16: KeyIcon] = mouseIcons.merging(systemIcons) { first, _ in first }

    private static let mouseIcons: [UInt16: KeyIcon] = Dictionary(uniqueKeysWithValues: (0xCD...0xDF).map { (UInt16($0), KeyIcon.mouse) })

    private static let systemIcons: [UInt16: KeyIcon] = [
        0x28: .enter, 0x29: .escape, 0x2A: .backspace, 0x2B: .tab, 0x2C: .space, 0x39: .capsLock,
        0x46: .printScreen, 0x4A: .home, 0x4B: .pageUp, 0x4C: .delete, 0x4D: .end, 0x4E: .pageDown,
        0x4F: .arrowRight, 0x50: .arrowLeft, 0x51: .arrowDown, 0x52: .arrowUp,
        0x7F: .mute, 0x80: .volumeUp, 0x81: .volumeDown,
        0xA8: .mute, 0xA9: .volumeUp, 0xAA: .volumeDown, 0xAB: .next, 0xAC: .previous,
        0xAD: .stop, 0xAE: .playPause, 0xB0: .eject, 0xBD: .brightnessUp, 0xBE: .brightnessDown,
        0xA5: .power,
        0xE0: .control, 0xE1: .shift, 0xE2: .option, 0xE3: .command,
        0xE4: .control, 0xE5: .shift, 0xE6: .option, 0xE7: .command,
    ]
}
