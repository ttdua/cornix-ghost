import Foundation
import Testing
@testable import CornixGhost

/// Per-key golden list for the fixture keymap. Each entry is derived from the QMK v6 keycode map
/// and the legend rules of the `keycode-legends` spec, not from the implementation's output.
@Suite struct KeycodeGoldenTests {
    struct Expected: Equatable {
        var face: Legend.Face
        var caption: String? = nil
        var targetLayer: Int? = nil
        var layerOp: LayerOp? = nil
        var transparent = false
        var badge: ProfileDot? = nil
        var isDestructive = false
    }

    private static func text(_ string: String, caption: String? = nil, isDestructive: Bool = false) -> Expected {
        Expected(face: .text(string), caption: caption, isDestructive: isDestructive)
    }

    private static func icon(_ icon: KeyIcon, caption: String? = nil) -> Expected {
        Expected(face: .icon(icon), caption: caption)
    }

    private static func bluetooth(caption: String? = nil, badge: ProfileDot? = nil, isDestructive: Bool = false) -> Expected {
        Expected(face: .icon(.bluetooth), caption: caption, badge: badge, isDestructive: isDestructive)
    }

    private static func momentary(_ layer: Int) -> Expected {
        Expected(face: .text(""), targetLayer: layer, layerOp: .mo)
    }

    /// Every distinct keycode of `spike/fixtures/cornix-keymap.bin` (137).
    static let golden: [UInt16: Expected] = [
        // KC_NO, KC_TRNS
        0x0000: text(""),
        0x0001: Expected(face: .text(""), transparent: true),
        // KC_A ... KC_Z (0x04-0x1D); the fixture uses all but those missing below
        0x0004: text("A"), 0x0005: text("B"), 0x0006: text("C"), 0x0007: text("D"), 0x0008: text("E"),
        0x0009: text("F"), 0x000A: text("G"), 0x000B: text("H"), 0x000C: text("I"), 0x000D: text("J"),
        0x000E: text("K"), 0x000F: text("L"), 0x0010: text("M"), 0x0011: text("N"), 0x0012: text("O"),
        0x0013: text("P"), 0x0014: text("Q"), 0x0015: text("R"), 0x0016: text("S"), 0x0017: text("T"),
        0x0018: text("U"), 0x0019: text("V"), 0x001A: text("W"), 0x001B: text("X"), 0x001C: text("Y"),
        0x001D: text("Z"),
        // KC_1 ... KC_0
        0x001E: text("1"), 0x001F: text("2"), 0x0020: text("3"), 0x0021: text("4"), 0x0022: text("5"),
        0x0023: text("6"), 0x0024: text("7"), 0x0025: text("8"), 0x0026: text("9"), 0x0027: text("0"),
        // Enter, Esc, Backspace, Tab, Space
        0x0028: icon(.enter), 0x0029: icon(.escape), 0x002A: icon(.backspace), 0x002B: icon(.tab),
        0x002C: icon(.space),
        // KC_MINS, EQL, LBRC, RBRC, BSLS, (0x32 NUHS unused), SCLN, QUOT, GRV, COMM, DOT, SLSH
        0x002D: text("-"), 0x002E: text("="), 0x002F: text("["), 0x0030: text("]"), 0x0031: text("\\"),
        0x0033: text(";"), 0x0034: text("'"), 0x0035: text("`"), 0x0036: text(","), 0x0037: text("."),
        0x0038: text("/"),
        // KC_F1 ... KC_F12 (0x3A-0x45)
        0x003A: text("F1"), 0x003B: text("F2"), 0x003C: text("F3"), 0x003D: text("F4"), 0x003E: text("F5"),
        0x003F: text("F6"), 0x0040: text("F7"), 0x0041: text("F8"), 0x0042: text("F9"), 0x0043: text("F10"),
        0x0044: icon(.desktop), 0x0045: text("F12"),
        // Home, PgUp, Delete, End, PgDn, Right, Left, Down, Up
        0x004A: icon(.home), 0x004B: text("Pg\nUp"), 0x004C: text("Del"), 0x004D: text("End"),
        0x004E: text("Pg\nDn"), 0x004F: icon(.arrowRight), 0x0050: icon(.arrowLeft),
        0x0051: icon(.arrowDown), 0x0052: icon(.arrowUp),
        // System power, audio mute/vol, media next/prev/play, brightness, mouse button 3
        0x00A5: icon(.power), 0x00A8: icon(.mute), 0x00A9: icon(.volumeUp), 0x00AA: icon(.volumeDown),
        0x00AB: icon(.next), 0x00AC: icon(.previous), 0x00AE: icon(.playPause),
        0x00BD: icon(.brightnessUp), 0x00BE: icon(.brightnessDown), 0x00D3: icon(.mouse, caption: "3"),
        // LCTL, LSFT, LALT, LGUI; RSFT and RGUI keep the R caption
        0x00E0: icon(.control), 0x00E1: icon(.shift), 0x00E2: icon(.option), 0x00E3: icon(.command),
        0x00E5: icon(.shift, caption: "R"), 0x00E7: icon(.command, caption: "R"),
        // LCTL(KC_UP): face is the key, modifiers are the caption
        0x0152: icon(.missionControl),
        // LSFT(1) ... LSFT(0): shifted digits
        0x021E: text("!"), 0x021F: text("@"), 0x0220: text("#"), 0x0221: text("$"), 0x0222: text("%"),
        0x0223: text("^"), 0x0224: text("&"), 0x0225: text("*"), 0x0226: text("("), 0x0227: text(")"),
        // LSFT of MINS, EQL, LBRC, RBRC, BSLS, SCLN, QUOT, GRV, COMM, DOT, SLSH
        0x022D: text("_"), 0x022E: text("+"), 0x022F: text("{"), 0x0230: text("}"), 0x0231: text("|"),
        0x0233: text(":"), 0x0234: text("\""), 0x0235: text("~"), 0x0236: text("<"), 0x0237: text(">"),
        0x0238: text("?"),
        // LSFT(RGHT/LEFT) has no shifted symbol: arrow face with shift caption; LALT, LSFT+LALT arrows
        0x024F: icon(.blockNarrowRight, caption: "Char"), 0x0250: icon(.blockNarrowLeft, caption: "Char"),
        0x044F: icon(.barRight, caption: "Word"), 0x0450: icon(.barLeft, caption: "Word"),
        0x064F: icon(.blockWideRight, caption: "Word"), 0x0650: icon(.blockWideLeft, caption: "Word"),
        // LGUI(A), LGUI(SPC), LGUI(RGHT), LGUI(LEFT), LCTL+LGUI(SPC), LSFT+LGUI(4), LSFT+LGUI(5)
        0x0804: text("A", caption: "⌘"), 0x082C: icon(.spotlight),
        0x084F: icon(.lineRight, caption: "Line"), 0x0850: icon(.lineLeft, caption: "Line"),
        0x092C: icon(.emoji), 0x0A21: icon(.crop, caption: "Crop"), 0x0A22: icon(.shot, caption: "Shot"),
        // MO(1) ... MO(4)
        0x5221: momentary(1), 0x5222: momentary(2), 0x5223: momentary(3), 0x5224: momentary(4),
        // QK_MACRO_0
        0x7700: icon(.macro, caption: "0"),
        // Custom keycodes: BT0, BT1, BT2, CLR_BT, SWITCH, CLR_PEER
        0x7E00: bluetooth(badge: .green), 0x7E01: bluetooth(badge: .red), 0x7E02: bluetooth(badge: .blue),
        0x7E05: bluetooth(caption: "✕", isDestructive: true), 0x7E06: text("USB\nBLE"),
        0x7E07: text("Peer", caption: "✕", isDestructive: true),
    ]

    private func layout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    private func distinctCodes(_ layout: VialLayout) -> Set<UInt16> {
        Set(layout.keymap.flatMap { $0.flatMap { $0 } })
    }

    private func expected(of legend: Legend) -> Expected {
        Expected(face: legend.face, caption: legend.caption, targetLayer: legend.targetLayer,
                 layerOp: legend.layerOp, transparent: legend.isTransparent, badge: legend.badge,
                 isDestructive: legend.isDestructive)
    }

    @Test func everyFixtureKeycodeHasGoldenEntry() throws {
        let layout = try layout()
        let used = distinctCodes(layout)
        let missing = used.subtracting(Self.golden.keys)
        let unused = Set(Self.golden.keys).subtracting(used)
        #expect(missing.isEmpty, "no golden entry: \(missing.sorted().map { String(format: "0x%04X", $0) })")
        #expect(unused.isEmpty, "unused golden entry: \(unused.sorted().map { String(format: "0x%04X", $0) })")
        #expect(used.count == 137)
    }

    @Test func everyFixtureKeycodeMapsToItsGoldenLegend() throws {
        let layout = try layout()
        for code in distinctCodes(layout).sorted() {
            let legend = KeycodeLegends.legend(for: code, custom: layout.customKeycodes)
            #expect(!legend.isFallback, "0x\(String(code, radix: 16, uppercase: true)) is a hex fallback")
            #expect(expected(of: legend) == Self.golden[code],
                    "0x\(String(code, radix: 16, uppercase: true)): got \(legend)")
        }
    }

    @Test func resolvedFixtureHasNoFallbackAndLayerKeysTintTheirTarget() throws {
        let layout = try layout()
        for (layer, rows) in layout.keymap.enumerated() {
            for (row, cols) in rows.enumerated() {
                for (col, code) in cols.enumerated() {
                    let key = LayerResolver.resolve(layout: layout, layer: layer, row: row, col: col) { "L\($0)" }
                    #expect(!key.isFallback, "layer \(layer) (\(row),\(col)) is a fallback")
                    if let golden = Self.golden[code], let target = golden.targetLayer, golden.layerOp != nil {
                        #expect(key.tintLayer == target)
                        #expect(key.caption == (golden.layerOp == .mo ? nil : "L\(target)"))
                    }
                }
            }
        }
    }

    /// Manual aid for the keyboard walkthrough: `CORNIX_DUMP_LEGENDS=1 swift test --filter dumpLegendTable`.
    @Test func dumpLegendTable() throws {
        guard ProcessInfo.processInfo.environment["CORNIX_DUMP_LEGENDS"] != nil else { return }
        let layout = try layout()
        for (layer, rows) in layout.keymap.enumerated() {
            print("== layer \(layer) ==")
            for (row, cols) in rows.enumerated() {
                for (col, code) in cols.enumerated() where code != 0 {
                    let key = LayerResolver.resolve(layout: layout, layer: layer, row: row, col: col) { "L\($0)" }
                    let face: String
                    switch key.face {
                    case .text(let string): face = string.replacingOccurrences(of: "\n", with: "/")
                    case .icon(let icon): face = "[\(icon.label)]"
                    }
                    let caption = key.caption.map { " (\($0))" } ?? ""
                    print(String(format: "(%d,%d) 0x%04X %@%@%@", row, col, code, face, caption, key.dimmed ? " ~" : ""))
                }
            }
        }
    }
}
