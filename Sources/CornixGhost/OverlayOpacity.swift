/// Whole-overlay opacity: editing and peeking lift it, hovering fades it. Pure, so the precedence is a test table.
enum OverlayOpacity {
    /// Opacity while the pointer is over the overlay outside edit mode.
    static let hovered = 0.1
    /// Change duration between opacity values, in seconds.
    static let fadeDuration = 0.15

    /// Edit mode wins over hover (never faded); hover wins over peek; peek lifts the setting to at least 0.9.
    static func value(setting: Double, hovered isHovered: Bool, editing: Bool, peeking: Bool) -> Double {
        if editing { return max(setting, 0.9) }
        if isHovered { return hovered }
        if peeking { return max(setting, 0.9) }
        return setting
    }
}
