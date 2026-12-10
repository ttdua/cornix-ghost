import Foundation

/// What a key shows: text, whether it is `KC_TRNS`, and the layer it switches to, if any.
struct Legend: Equatable {
    var text: String
    var isTransparent = false
    var targetLayer: Int?
}

/// Maps QMK v6 keycodes to legends. Ranges not handled here fall back to the hex form.
enum KeycodeLegends {
    private enum Range {
        static let mods: ClosedRange<UInt16> = 0x0100...0x1FFF
        static let modTap: ClosedRange<UInt16> = 0x2000...0x3FFF
        static let layerTap: ClosedRange<UInt16> = 0x4000...0x4FFF
        static let layerKeys: ClosedRange<UInt16> = 0x5200...0x52DF
        static let macro: ClosedRange<UInt16> = 0x7700...0x777F
        static let kb: ClosedRange<UInt16> = 0x7E00...0x7E3F
    }

    /// Bit layout inside a 16-bit keycode.
    private enum Bits {
        static let byteMask: UInt16 = 0xFF
        static let modMask: UInt16 = 0x1F
        static let layerTapLayerMask: UInt16 = 0x0F
        static let layerKeyStride: UInt16 = 0x20
    }

    /// Layer-key families in `Range.layerKeys`, indexed by `(code - base) / layerKeyStride`.
    private static let layerKeyNames = ["TO", "MO", "DF", "TG", "OSL", "OSM", "TT"]
    private static let oneShotModIndex = layerKeyNames.firstIndex(of: "OSM")

    static func legend(for code: UInt16, custom: [CustomKeycode]) -> Legend {
        switch code {
        case 0x0000: return Legend(text: "")
        case 0x0001: return Legend(text: "", isTransparent: true)
        case 0x0002...0x00FF: return basic(code)
        case Range.mods: return modified(code)
        case Range.modTap: return tapKey(code, layer: nil)
        case Range.layerTap: return tapKey(code, layer: Int((code >> 8) & Bits.layerTapLayerMask))
        case Range.layerKeys: return layerKey(code)
        case Range.macro: return Legend(text: "M\(code - Range.macro.lowerBound)")
        case Range.kb: return customKey(code, custom: custom)
        default: return hex(code)
        }
    }

    private static func hex(_ code: UInt16) -> Legend {
        Legend(text: String(format: "0x%04X", code))
    }

    private static func basic(_ code: UInt16) -> Legend {
        KeycodeTables.basic(code).map { Legend(text: $0) } ?? hex(code)
    }

    /// `LGUI(x)` style wrappers: modifier symbols followed by the basic key.
    private static func modified(_ code: UInt16) -> Legend {
        guard
            let mods = KeycodeTables.modifiers((code >> 8) & Bits.modMask),
            let key = KeycodeTables.basic(code & Bits.byteMask)
        else { return hex(code) }
        return Legend(text: mods + key)
    }

    /// Mod-tap and layer-tap show the tap key; layer-tap also carries its layer.
    private static func tapKey(_ code: UInt16, layer: Int?) -> Legend {
        guard let key = KeycodeTables.basic(code & Bits.byteMask) else { return hex(code) }
        return Legend(text: key, targetLayer: layer)
    }

    private static func layerKey(_ code: UInt16) -> Legend {
        let operand = code & Bits.modMask
        let index = Int((code - Range.layerKeys.lowerBound) / Bits.layerKeyStride)
        guard index < layerKeyNames.count else { return hex(code) }
        if index == oneShotModIndex {
            guard let mods = KeycodeTables.modifiers(operand) else { return hex(code) }
            return Legend(text: mods)
        }
        return Legend(text: "\(layerKeyNames[index])(\(operand))", targetLayer: Int(operand))
    }

    private static func customKey(_ code: UInt16, custom: [CustomKeycode]) -> Legend {
        let index = Int(code - Range.kb.lowerBound)
        guard custom.indices.contains(index) else { return hex(code) }
        return Legend(text: custom[index].shortName)
    }
}
