import Foundation

/// What to draw on a key cap.
struct KeyLegend: Equatable {
    var main: String = ""
    var sub: String?
    /// Hex color for the main text (layer-switch keys use their target layer's color).
    var mainColorHex: String?
    var subColorHex: String?
    /// KC_TRNS: the legend shown is borrowed from the base layer.
    var isTransparent = false
    /// KC_NO or unassigned.
    var isEmpty = false
}

enum KeyLabels {
    static func legend(forKeyAt index: Int, layer position: Int, in layers: [OryxLayer]) -> KeyLegend {
        guard let layer = layers.first(where: { $0.position == position }),
              let key = layer.key(at: index) else {
            return KeyLegend(isEmpty: true)
        }
        if isTransparent(key), position != 0, let base = layers.first(where: { $0.position == 0 })?.key(at: index) {
            var borrowed = legend(for: base, layers: layers)
            borrowed.isTransparent = true
            return borrowed
        }
        return legend(for: key, layers: layers)
    }

    static func legend(for key: OryxKey, layers: [OryxLayer]) -> KeyLegend {
        var legend = KeyLegend()

        let tap = key.tap.flatMap { describe($0, layers: layers) }
        let hold = key.hold.flatMap { describe($0, layers: layers) }
        let doubleTap = key.doubleTap.flatMap { describe($0, layers: layers) }

        if let emoji = key.emoji, !emoji.isEmpty {
            legend.main = emoji
        } else if let label = key.customLabel, !label.isEmpty {
            legend.main = label
        } else if let tap {
            legend.main = tap.text
            legend.mainColorHex = tap.colorHex
        } else if let hold {
            // Hold-only keys (e.g. a plain hold-for-Shift) show the hold action as the main legend.
            legend.main = hold.text
            legend.mainColorHex = hold.colorHex
            return legend
        }

        if let hold {
            legend.sub = hold.text
            legend.subColorHex = hold.colorHex
        } else if let doubleTap {
            legend.sub = "2× " + doubleTap.text
            legend.subColorHex = doubleTap.colorHex
        }

        if legend.main.isEmpty && legend.sub == nil {
            legend.isEmpty = true
        }
        return legend
    }

    static func isTransparent(_ key: OryxKey) -> Bool {
        let code = key.tap?.code ?? ""
        // A macro key also has the code KC_TRANSPARENT, but it is a key of its own.
        if key.tap?.macro != nil { return false }
        return (code == "KC_TRANSPARENT" || code == "KC_TRNS") && key.hold?.code == nil
    }

    private static let blankCodes: Set<String> = ["", "KC_NO", "KC_TRANSPARENT", "KC_TRNS"]

    /// Legend for a macro without a label of its own: its name, or else its keystrokes.
    static func macroLabel(_ macro: OryxMacro) -> String {
        let name = (macro.name ?? "").trimmingCharacters(in: .whitespaces)
        if !name.isEmpty { return name }
        var steps: [String] = []
        for step in macro.keys ?? [] {
            guard let code = step.code, !blankCodes.contains(code) else { continue }
            steps.append((step.modifiers?.symbols ?? "") + label(for: code))
        }
        if steps.isEmpty { return "Macro" }
        let joined = steps.joined(separator: " ")
        return joined.count > 9 ? String(joined.prefix(8)) + "…" : joined
    }

    /// Label for a single action (used for combo results).
    static func actionLabel(_ action: OryxAction, layers: [OryxLayer]) -> (text: String, colorHex: String?)? {
        describe(action, layers: layers).map { ($0.text, $0.colorHex) }
    }

    // MARK: Actions

    private struct Described {
        var text: String
        var colorHex: String?
    }

    private static let layerPrefixes: [String: String] = [
        "MO": "", "LT": "", "LM": "", "TG": "⇄", "TT": "⇄", "TO": "→", "OSL": "1×", "DF": "⌂",
    ]

    private static func describe(_ action: OryxAction, layers: [OryxLayer]) -> Described? {
        if let macro = action.macro {
            return Described(text: macroLabel(macro))
        }
        guard let code = action.code, !code.isEmpty, code != "KC_NO" else { return nil }

        if let prefix = layerPrefixes[code], let target = action.layer {
            let name = layers.first { $0.position == target }?.title ?? "L\(target)"
            return Described(text: prefix + name, colorHex: LayerPalette.hex(for: target, in: layers))
        }
        if code == "RGB" {
            return Described(text: "●", colorHex: action.color)
        }
        if code == "KC_TRANSPARENT" || code == "KC_TRNS" {
            return Described(text: "▽")
        }
        let mods = action.modifiers?.symbols ?? ""
        return Described(text: mods + label(for: code))
    }

    // MARK: Keycodes

    static func label(for code: String) -> String {
        if let known = names[code] { return known }
        // Letters, digits and F-keys: KC_A -> A, KC_1 -> 1, KC_F12 -> F12
        if code.hasPrefix("KC_") {
            let rest = String(code.dropFirst(3))
            if rest.count == 1 { return rest }
            if rest.hasPrefix("F"), Int(rest.dropFirst()) != nil { return rest }
            if rest.hasPrefix("KP_") { return "kp" + rest.dropFirst(3) }
        }
        return fallback(code)
    }

    private static func fallback(_ code: String) -> String {
        var text = code
        for prefix in ["KC_", "QK_", "MAC_", "RGB_"] where text.hasPrefix(prefix) {
            text = String(text.dropFirst(prefix.count))
            break
        }
        let words = text.split(separator: "_").map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }
        let joined = words.joined(separator: " ")
        return joined.count > 9 ? String(joined.prefix(8)) + "…" : joined
    }

    private static let names: [String: String] = [
        // Whitespace / editing
        "KC_ENTER": "⏎", "KC_ENT": "⏎", "KC_ESCAPE": "Esc", "KC_ESC": "Esc",
        "KC_BSPC": "⌫", "KC_BACKSPACE": "⌫", "KC_DELETE": "⌦", "KC_DEL": "⌦",
        "KC_TAB": "⇥", "KC_SPACE": "␣", "KC_SPC": "␣", "KC_CAPS": "⇪", "KC_CAPS_LOCK": "⇪",
        "KC_INSERT": "Ins", "KC_INS": "Ins", "KC_PSCR": "PrtSc", "KC_PRINT_SCREEN": "PrtSc",
        "KC_APPLICATION": "Menu", "KC_APP": "Menu",
        // Navigation
        "KC_LEFT": "←", "KC_RIGHT": "→", "KC_UP": "↑", "KC_DOWN": "↓",
        "KC_HOME": "Home", "KC_END": "End",
        "KC_PAGE_UP": "PgUp", "KC_PGUP": "PgUp", "KC_PAGE_DOWN": "PgDn", "KC_PGDN": "PgDn",
        // Modifiers
        "KC_LEFT_SHIFT": "⇧", "KC_LSFT": "⇧", "KC_RIGHT_SHIFT": "⇧", "KC_RSFT": "⇧",
        "KC_LEFT_CTRL": "⌃", "KC_LCTL": "⌃", "KC_RIGHT_CTRL": "⌃", "KC_RCTL": "⌃",
        "KC_LEFT_ALT": "⌥", "KC_LALT": "⌥", "KC_RIGHT_ALT": "⌥", "KC_RALT": "⌥",
        "KC_LEFT_GUI": "⌘", "KC_LGUI": "⌘", "KC_RIGHT_GUI": "⌘", "KC_RGUI": "⌘",
        "KC_HYPR": "Hyper", "KC_MEH": "Meh",
        // Punctuation
        "KC_MINUS": "-", "KC_MINS": "-", "KC_EQUAL": "=", "KC_EQL": "=",
        "KC_LBRC": "[", "KC_LEFT_BRACKET": "[", "KC_RBRC": "]", "KC_RIGHT_BRACKET": "]",
        "KC_BSLS": "\\", "KC_BACKSLASH": "\\", "KC_SCLN": ";", "KC_SEMICOLON": ";",
        "KC_QUOTE": "'", "KC_QUOT": "'", "KC_GRAVE": "`", "KC_GRV": "`",
        "KC_COMMA": ",", "KC_COMM": ",", "KC_DOT": ".", "KC_SLASH": "/", "KC_SLSH": "/",
        "KC_EXLM": "!", "KC_AT": "@", "KC_HASH": "#", "KC_DLR": "$", "KC_PERC": "%",
        "KC_CIRC": "^", "KC_AMPR": "&", "KC_ASTR": "*", "KC_LPRN": "(", "KC_RPRN": ")",
        "KC_UNDS": "_", "KC_PLUS": "+", "KC_LCBR": "{", "KC_RCBR": "}", "KC_PIPE": "|",
        "KC_COLN": ":", "KC_DQUO": "\"", "KC_DQT": "\"", "KC_TILD": "~", "KC_TILDE": "~",
        "KC_LABK": "<", "KC_LT": "<", "KC_RABK": ">", "KC_GT": ">", "KC_QUES": "?",
        // Media / system
        "KC_AUDIO_VOL_UP": "Vol+", "KC_VOLU": "Vol+", "KC_AUDIO_VOL_DOWN": "Vol−", "KC_VOLD": "Vol−",
        "KC_AUDIO_MUTE": "Mute", "KC_MUTE": "Mute",
        "KC_MEDIA_PLAY_PAUSE": "⏯", "KC_MPLY": "⏯", "KC_MEDIA_NEXT_TRACK": "⏭", "KC_MNXT": "⏭",
        "KC_MEDIA_PREV_TRACK": "⏮", "KC_MPRV": "⏮", "KC_MEDIA_STOP": "⏹", "KC_MSTP": "⏹",
        "KC_BRIGHTNESS_UP": "☀︎+", "KC_BRIU": "☀︎+", "KC_BRIGHTNESS_DOWN": "☀︎−", "KC_BRID": "☀︎−",
        "MAC_MISSION_CONTROL": "Mission", "MAC_LAUNCHPAD": "Launch", "MAC_SPOTLIGHT": "Spot",
        "MAC_DND": "DND", "MAC_LOCK": "Lock", "MAC_DICTATION": "Dictate",
        // Mouse
        "KC_MS_BTN1": "Click", "KC_BTN1": "Click", "MS_BTN1": "Click",
        "KC_MS_BTN2": "R-Click", "KC_BTN2": "R-Click", "MS_BTN2": "R-Click",
        "KC_MS_BTN3": "M-Click", "KC_BTN3": "M-Click", "MS_BTN3": "M-Click",
        "KC_MS_UP": "M↑", "KC_MS_DOWN": "M↓", "KC_MS_LEFT": "M←", "KC_MS_RIGHT": "M→",
        "KC_MS_WH_UP": "W↑", "KC_MS_WH_DOWN": "W↓", "KC_MS_WH_LEFT": "W←", "KC_MS_WH_RIGHT": "W→",
        "KC_MS_ACCEL0": "Acc0", "KC_MS_ACCEL1": "Acc1", "KC_MS_ACCEL2": "Acc2",
        "DRAG_SCROLL": "Scroll", "TOGGLE_SCROLL": "Scroll⇄", "NAVIGATOR_INC_CPI": "CPI+", "NAVIGATOR_DEC_CPI": "CPI−",
        "NAVIGATOR_TURBO": "Turbo", "NAVIGATOR_AIM": "Aim",
        // Lighting
        "RGB_TOG": "RGB", "RGB_MODE_FORWARD": "RGB▸", "RGB_MOD": "RGB▸", "RGB_MODE_REVERSE": "◂RGB",
        "RGB_VAI": "☼+", "RGB_VAD": "☼−", "RGB_HUI": "Hue+", "RGB_HUD": "Hue−",
        "RGB_SAI": "Sat+", "RGB_SAD": "Sat−", "RGB_SPI": "Spd+", "RGB_SPD": "Spd−",
        "RGB_SLD": "Solid", "TOGGLE_LAYER_COLOR": "LyrClr", "LED_LEVEL": "LED",
        // Firmware / features
        "QK_BOOT": "Boot", "RESET": "Boot", "QK_LLCK": "Lock", "QK_LAYER_LOCK": "Lock",
        "CW_TOGG": "CapsWd", "QK_CAPS_WORD_TOGGLE": "CapsWd", "QK_REP": "Repeat", "QK_AREP": "AltRep",
        "KC_NO": "", "XXXXXXX": "",
    ]
}

/// Colors used for layer badges and for keys that switch to a layer.
enum LayerPalette {
    static let colors = ["#A9B1D6", "#7AA2F7", "#F7768E", "#9ECE6A", "#E0AF68", "#BB9AF7", "#7DCFFF", "#FF9E64"]

    static func hex(for position: Int, in layers: [OryxLayer]) -> String {
        if let custom = layers.first(where: { $0.position == position })?.color, !custom.isEmpty {
            return custom
        }
        return colors[((position % colors.count) + colors.count) % colors.count]
    }
}
