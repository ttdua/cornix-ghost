import SwiftUI

/// Ten fixed tints, one per layer; layers past nine reuse them.
enum LayerPalette {
    private static let colors: [Color] = [
        Color(red: 0.55, green: 0.55, blue: 0.60), // 0 grey
        Color(red: 0.25, green: 0.52, blue: 0.96), // 1 blue
        Color(red: 0.20, green: 0.72, blue: 0.45), // 2 green
        Color(red: 0.96, green: 0.62, blue: 0.15), // 3 orange
        Color(red: 0.80, green: 0.32, blue: 0.85), // 4 purple
        Color(red: 0.92, green: 0.30, blue: 0.35), // 5 red
        Color(red: 0.15, green: 0.76, blue: 0.80), // 6 teal
        Color(red: 0.90, green: 0.78, blue: 0.20), // 7 yellow
        Color(red: 0.95, green: 0.45, blue: 0.65), // 8 pink
        Color(red: 0.50, green: 0.40, blue: 0.90), // 9 indigo
    ]

    static func color(for layer: Int) -> Color {
        colors[((layer % colors.count) + colors.count) % colors.count]
    }
}
