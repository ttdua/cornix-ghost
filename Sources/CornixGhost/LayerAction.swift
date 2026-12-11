import Foundation

/// A QMK keycode that changes the active layer.
enum LayerAction: Equatable {
    case momentary(Int), toggle(Int), to(Int), defaultLayer(Int), oneShot(Int), layerTap(Int), tapToggle(Int)

    /// Family index within `KeycodeLegends.Range.layerKeys`, one per stride step.
    private enum Family: UInt16 {
        case to, momentary, defaultLayer, toggle, oneShot, oneShotMod, tapToggle
    }

    private static let layerKeyStride: UInt16 = 0x20
    private static let operandMask: UInt16 = 0x1F
    private static let layerTapLayerMask: UInt16 = 0x0F
    private static let plainModifierRange: ClosedRange<UInt16> = 0x00E0...0x00E7
    private static let oneShotModRange: ClosedRange<UInt16> = 0x52A0...0x52BF

    /// Decodes a layer-changing keycode. Returns nil for plain keys and for `OSM`, which is a modifier, not a layer action.
    static func decode(_ code: UInt16) -> LayerAction? {
        if KeycodeLegends.Range.layerTap.contains(code) {
            return .layerTap(Int((code >> 8) & layerTapLayerMask))
        }
        let keys = KeycodeLegends.Range.layerKeys
        guard keys.contains(code) else { return nil }
        let operand = Int(code & operandMask)
        let index = (code - keys.lowerBound) / layerKeyStride
        switch Family(rawValue: index) {
        case .to: return .to(operand)
        case .momentary: return .momentary(operand)
        case .defaultLayer: return .defaultLayer(operand)
        case .toggle: return .toggle(operand)
        case .oneShot: return .oneShot(operand)
        case .tapToggle: return .tapToggle(operand)
        case .oneShotMod, nil: return nil
        }
    }

    /// True for plain modifier keys (`KC_LCTL…KC_RGUI`) and `OSM`. Wrapped codes such as `LGUI(C)` are false.
    static func isModifier(_ code: UInt16) -> Bool {
        plainModifierRange.contains(code) || oneShotModRange.contains(code)
    }
}
