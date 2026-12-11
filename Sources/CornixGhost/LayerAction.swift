import Foundation

/// A QMK keycode that changes the active layer.
enum LayerAction: Equatable {
    case momentary(Int), toggle(Int), to(Int), defaultLayer(Int), oneShot(Int), layerTap(Int), tapToggle(Int)

    private static let layerTapRange: ClosedRange<UInt16> = 0x4000...0x4FFF
    private static let layerKeyRange = KeycodeLegends.Range.layerKeys
    private static let layerKeyStride: UInt16 = 0x20
    private static let operandMask: UInt16 = 0x1F
    private static let plainModifierRange: ClosedRange<UInt16> = 0x00E0...0x00E7
    private static let oneShotModRange: ClosedRange<UInt16> = 0x52A0...0x52BF

    /// Decodes a layer-changing keycode. Returns nil for plain keys and for `OSM`, which is a modifier, not a layer action.
    static func decode(_ code: UInt16) -> LayerAction? {
        if layerTapRange.contains(code) {
            return .layerTap(Int((code >> 8) & 0x0F))
        }
        guard layerKeyRange.contains(code) else { return nil }
        let operand = Int(code & operandMask)
        switch (code - layerKeyRange.lowerBound) / layerKeyStride {
        case 0: return .to(operand)
        case 1: return .momentary(operand)
        case 2: return .defaultLayer(operand)
        case 3: return .toggle(operand)
        case 4: return .oneShot(operand)
        case 6: return .tapToggle(operand)
        default: return nil
        }
    }

    /// True for plain modifier keys (`KC_LCTL…KC_RGUI`) and `OSM`. Wrapped codes such as `LGUI(C)` are false.
    static func isModifier(_ code: UInt16) -> Bool {
        plainModifierRange.contains(code) || oneShotModRange.contains(code)
    }
}
