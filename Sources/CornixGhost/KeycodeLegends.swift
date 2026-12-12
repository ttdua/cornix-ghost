import Foundation

/// Icon ids drawn by the view; `label` is the plain-text name used where no icon can be shown.
enum KeyIcon: Equatable {
    case shift, control, option, command, capsLock, backspace, enter, tab, escape, space
    case arrowUp, arrowDown, arrowLeft, arrowRight
    case playPause, next, previous, stop, volumeUp, volumeDown, mute, brightnessUp, brightnessDown
    case eject, printScreen, home, bluetooth, power, mouse
    case debug, make, autoShift, combo, record, stopCircle, playCircle, capsWord, repeatKey
    case layerLock, keyLock, tapDance, pin, layerMods
    case spotlight, emoji, desktop, missionControl, crop, shot, lineLeft, lineRight, macro
    /// Drawn by `ArrowCursorGlyph`: a left or right arrow ending in a bar, a character block or a word block.
    case barLeft, barRight, blockNarrowLeft, blockNarrowRight, blockWideLeft, blockWideRight

    var label: String {
        switch self {
        case .shift: return "Shift"
        case .control: return "Control"
        case .option: return "Option"
        case .command: return "Command"
        case .capsLock: return "Caps Lock"
        case .backspace: return "Backspace"
        case .enter: return "Enter"
        case .tab: return "Tab"
        case .escape: return "Esc"
        case .space: return "Space"
        case .arrowUp: return "Up"
        case .arrowDown: return "Down"
        case .arrowLeft: return "Left"
        case .arrowRight: return "Right"
        case .playPause: return "Play/Pause"
        case .next: return "Next"
        case .previous: return "Previous"
        case .stop: return "Stop"
        case .volumeUp: return "Volume Up"
        case .volumeDown: return "Volume Down"
        case .mute: return "Mute"
        case .brightnessUp: return "Brightness Up"
        case .brightnessDown: return "Brightness Down"
        case .eject: return "Eject"
        case .printScreen: return "Print Screen"
        case .home: return "Home"
        case .bluetooth: return "Bluetooth"
        case .power: return "Power"
        case .mouse: return "Mouse"
        case .debug: return "Debug"
        case .make: return "Make"
        case .autoShift: return "Auto-shift"
        case .combo: return "Combos"
        case .record: return "Record"
        case .stopCircle: return "Stop"
        case .playCircle: return "Play"
        case .capsWord: return "Caps Word"
        case .repeatKey: return "Repeat"
        case .layerLock: return "Layer Lock"
        case .keyLock: return "Key Lock"
        case .tapDance: return "Tap Dance"
        case .pin: return "Pin"
        case .layerMods: return "Layer Mods"
        case .spotlight: return "Spotlight"
        case .emoji: return "Emoji"
        case .desktop: return "Desktop"
        case .missionControl: return "Mission Control"
        case .crop: return "Screenshot Area"
        case .shot: return "Screenshot"
        case .lineLeft: return "Line Start"
        case .lineRight: return "Line End"
        case .macro: return "Macro"
        case .barLeft: return "Bar Left"
        case .barRight: return "Bar Right"
        case .blockNarrowLeft: return "Character Left"
        case .blockNarrowRight: return "Character Right"
        case .blockWideLeft: return "Word Left"
        case .blockWideRight: return "Word Right"
        }
    }

    /// The glyph style and direction for a code-drawn cursor arrow; nil for every other icon.
    var cursorArrow: (style: ArrowCursorGlyph.Style, pointsLeft: Bool)? {
        switch self {
        case .barLeft: return (.bar, true)
        case .barRight: return (.bar, false)
        case .blockNarrowLeft: return (.blockNarrow, true)
        case .blockNarrowRight: return (.blockNarrow, false)
        case .blockWideLeft: return (.blockWide, true)
        case .blockWideRight: return (.blockWide, false)
        default: return nil
        }
    }
}

/// Profile colour of a Bluetooth key; drawn in a fixed colour, whatever the layer tint.
enum ProfileDot: Equatable { case green, red, blue }

/// Layer operation of a layer key (`MO`, `TG`, `TO`, `DF`, `OSL`, `TT`) or layer-tap (`lt`).
enum LayerOp: Equatable { case mo, tg, to, df, osl, tt, lt, lm }

/// What a key shows: a face, an optional caption, the layer it switches to and how, and two flags.
struct Legend: Equatable {
    enum Face: Equatable {
        case text(String)
        case icon(KeyIcon)
    }

    var face: Face
    var caption: String? = nil
    var isTransparent = false
    var targetLayer: Int? = nil
    var layerOp: LayerOp? = nil
    /// The face is the hex form of a keycode that has no legend.
    var isFallback = false
    /// Profile dot drawn over a Bluetooth glyph.
    var badge: ProfileDot? = nil
    /// The key has an irreversible or disruptive effect; the view marks it with a red outline.
    var isDestructive = false

    /// The text of a text face; empty for an icon.
    var text: String {
        if case .text(let string) = face { return string }
        return ""
    }
}

/// Maps QMK v6 keycodes to legends. Ranges not handled here fall back to the hex form.
enum KeycodeLegends {
    enum Range {
        static let mods: ClosedRange<UInt16> = 0x0100...0x1FFF
        static let modTap: ClosedRange<UInt16> = 0x2000...0x3FFF
        static let layerTap: ClosedRange<UInt16> = 0x4000...0x4FFF
        static let layerKeys: ClosedRange<UInt16> = 0x5200...0x52DF
        static let macro: ClosedRange<UInt16> = 0x7700...0x777F
        static let kb: ClosedRange<UInt16> = 0x7E00...0x7E3F
        static let special: ClosedRange<UInt16> = 0x5000...0x7FFF
    }

    /// Bit layout inside a 16-bit keycode.
    private enum Bits {
        static let byteMask: UInt16 = 0xFF
        static let modMask: UInt16 = 0x1F
        static let layerTapLayerMask: UInt16 = 0x0F
        static let layerKeyStride: UInt16 = 0x20
    }

    /// Layer-key families in `Range.layerKeys`, indexed by `(code - base) / layerKeyStride`; nil is one-shot mods.
    private static let layerKeyFamilies: [(op: LayerOp, face: String)?] = [
        (.to, "To"), (.mo, ""), (.df, "Def"), (.tg, "Tgl"),
        (.osl, "1x"), nil, (.tt, "Tap"),
    ]

    private static let shiftOnly: Set<UInt16> = [0x02, 0x12]
    private static let modifierIcons: [(bit: UInt16, icon: KeyIcon)] = [
        (0x01, .control), (0x02, .shift), (0x04, .option), (0x08, .command),
    ]

    static func legend(for code: UInt16, custom: [CustomKeycode]) -> Legend {
        switch code {
        case 0x0000: return Legend(face: .text(""))
        case 0x0001: return Legend(face: .text(""), isTransparent: true)
        case 0x0002...0x00FF: return basic(code)
        case Range.mods: return modified(code)
        case Range.modTap: return tapKey(code, layer: nil)
        case Range.layerTap: return tapKey(code, layer: Int((code >> 8) & Bits.layerTapLayerMask))
        case Range.layerKeys: return layerKey(code)
        case Range.macro: return Legend(face: .icon(.macro), caption: "\(code - Range.macro.lowerBound)")
        case Range.kb: return customKey(code, custom: custom)
        default: return special(code)
        }
    }

    /// Legend of a Cornix firmware custom keycode by its `name`, or nil when the name is not in the table.
    static func cornixLegend(named name: String) -> Legend? { cornixLegends[name] }

    private static let cornixLegends: [String: Legend] = [
        "BT0": Legend(face: .icon(.bluetooth), badge: .green),
        "BT1": Legend(face: .icon(.bluetooth), badge: .red),
        "BT2": Legend(face: .icon(.bluetooth), badge: .blue),
        "NEXT_BT": Legend(face: .icon(.bluetooth), caption: "→"),
        "PREV_BT": Legend(face: .icon(.bluetooth), caption: "←"),
        "CLR_BT": Legend(face: .icon(.bluetooth), caption: "✕", isDestructive: true),
        "SWITCH": Legend(face: .text("USB\nBLE")),
        "CLR_PEER": Legend(face: .text("Peer"), caption: "✕", isDestructive: true),
    ]

    private static func hex(_ code: UInt16) -> Legend {
        Legend(face: .text(String(format: "0x%04X", code)), isFallback: true)
    }

    /// Special codes come from `LegendTable`; a code no row claims shows its hex form.
    private static func special(_ code: UInt16) -> Legend {
        guard Range.special.contains(code), let legend = LegendTable.legend(for: code) else { return hex(code) }
        return legend
    }

    /// Face of an unwrapped basic key: its icon if it has one, else its text. Nil for an unknown key.
    private static func face(_ code: UInt16) -> Legend.Face? {
        if let icon = KeycodeTables.icon(code) { return .icon(icon) }
        return KeycodeTables.basic(code).map { .text($0) }
    }

    /// Right-hand modifier keys keep the `R` marker as a caption; mouse keys carry their button, arrow or `Acl` caption.
    private static func basic(_ code: UInt16) -> Legend {
        guard let face = face(code) else { return hex(code) }
        let rightHand = (0xE4...0xE7).contains(code)
        return Legend(face: face, caption: rightHand ? "R" : KeycodeTables.mouseCaption(code))
    }

    /// System chords keyed by exact keycode; right-hand variants are not listed.
    private static let systemChords: [UInt16: Legend] = [
        0x082C: Legend(face: .icon(.spotlight)),
        0x092C: Legend(face: .icon(.emoji)),
        0x0152: Legend(face: .icon(.missionControl)),
        0x0A21: Legend(face: .icon(.crop), caption: "Crop"),
        0x0A22: Legend(face: .icon(.shot), caption: "Shot"),
    ]

    private enum Arrow {
        static let right: UInt16 = 0x4F
        static let left: UInt16 = 0x50
        static let rightHandBit: UInt16 = 0x10
    }

    /// Cursor-movement chords on Left/Right: Cmd line, Alt word jump, Shift character, Shift+Alt word select. Right-hand bit ignored.
    private static func arrowChord(mods: UInt16, key: UInt16) -> Legend? {
        guard key == Arrow.left || key == Arrow.right else { return nil }
        let toLeft = key == Arrow.left
        let rule: (KeyIcon, KeyIcon, String)
        switch mods & ~Arrow.rightHandBit {
        case 0x08: rule = (.lineLeft, .lineRight, "Line")
        case 0x04: rule = (.barLeft, .barRight, "Word")
        case 0x02: rule = (.blockNarrowLeft, .blockNarrowRight, "Char")
        case 0x06: rule = (.blockWideLeft, .blockWideRight, "Word")
        default: return nil
        }
        return Legend(face: .icon(toLeft ? rule.0 : rule.1), caption: rule.2)
    }

    /// `LGUI(x)` style wrappers: system chord table, then arrow chords, then a lone Shift shows the shifted symbol; otherwise the key's face with the modifier symbols as caption.
    private static func modified(_ code: UInt16) -> Legend {
        if let chord = systemChords[code] { return chord }
        let key = code & Bits.byteMask
        let mods = (code >> 8) & Bits.modMask
        if let chord = arrowChord(mods: mods, key: key) { return chord }
        if shiftOnly.contains(mods), let symbol = KeycodeTables.shifted(key) {
            return Legend(face: .text(symbol))
        }
        guard let caption = KeycodeTables.modifiers(mods), let face = face(key) else { return hex(code) }
        return Legend(face: face, caption: caption)
    }

    /// Mod-tap shows the tap key with the hold modifiers as caption; layer-tap shows it with its layer.
    private static func tapKey(_ code: UInt16, layer: Int?) -> Legend {
        guard let face = face(code & Bits.byteMask) else { return hex(code) }
        if let layer {
            return Legend(face: face, targetLayer: layer, layerOp: .lt)
        }
        return Legend(face: face, caption: KeycodeTables.modifiers((code >> 8) & Bits.modMask))
    }

    private static func layerKey(_ code: UInt16) -> Legend {
        let operand = code & Bits.modMask
        let index = Int((code - Range.layerKeys.lowerBound) / Bits.layerKeyStride)
        guard layerKeyFamilies.indices.contains(index) else { return hex(code) }
        guard let family = layerKeyFamilies[index] else { return oneShotMods(code, operand) }
        return Legend(face: .text(family.face), targetLayer: Int(operand), layerOp: family.op)
    }

    /// One modifier shows its icon (right-hand adds the `R` caption); several show their symbols.
    private static func oneShotMods(_ code: UInt16, _ operand: UInt16) -> Legend {
        guard let symbols = KeycodeTables.modifiers(operand) else { return hex(code) }
        let held = modifierIcons.filter { operand & $0.bit != 0 }
        guard held.count == 1 else { return Legend(face: .text(symbols)) }
        return Legend(face: .icon(held[0].icon), caption: operand & 0x10 != 0 ? "R" : nil)
    }

    private static func customKey(_ code: UInt16, custom: [CustomKeycode]) -> Legend {
        let index = Int(code - Range.kb.lowerBound)
        guard custom.indices.contains(index) else { return hex(code) }
        let keycode = custom[index]
        return cornixLegend(named: keycode.name) ?? Legend(face: .text(keycode.shortName))
    }
}
