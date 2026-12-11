import Foundation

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
