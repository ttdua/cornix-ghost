import Foundation
import SwiftUI

/// Pure colour choices for a lit key.
enum KeyGlowColor {
    /// Rainbow hue (0...0.85) from the key's horizontal position; static, it does not cycle.
    static func hue(centerX: Double, boardWidth: Double) -> Double {
        guard boardWidth > 0 else { return 0 }
        return centerX / boardWidth * 0.85
    }

    /// The layer whose colour a lit key takes: the target of a held layer key, else the shown layer.
    static func layer(held target: Int?, shown: Int) -> Int {
        target ?? shown
    }
}

/// Inputs that colour a lit key, shared by every key of the board.
struct GlowStyle: Equatable {
    var colorMode: KeyColorMode
    var shownLayer: Int
    /// Board width in key units, for the rainbow hue.
    var boardWidth: Double

    /// Colour of a ripple pulse: a key that only receives a pulse never takes a layer key's target colour.
    func pulseColor(for key: KLEKey, origin: CGPoint) -> Color {
        color(for: key, tintLayer: nil, origin: origin)
    }

    /// A held layer key shows its target's colour in both modes; otherwise the shown layer's colour, or the
    /// rainbow hue of the key's rotated centre.
    func color(for key: KLEKey, tintLayer: Int?, origin: CGPoint) -> Color {
        if tintLayer != nil || colorMode == .layerColors {
            let layer = KeyGlowColor.layer(held: tintLayer, shown: shownLayer)
            return layer == 0 ? Color(white: 0.92) : LayerPalette.color(for: layer)
        }
        let hue = KeyGlowColor.hue(centerX: KeyBounds.centre(of: key).x - origin.x, boardWidth: boardWidth)
        return Color(hue: hue, saturation: 0.75, brightness: 1)
    }
}
