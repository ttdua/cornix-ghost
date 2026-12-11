import AppKit

/// Picks the text and point size that fit a legend on a key cap, as a pure function of text, width and base size.
enum LegendFit {
    struct Result: Equatable {
        let text: String
        let size: CGFloat
        /// No fit at the smallest size, even with a short form: the text is drawn truncated with an ellipsis.
        let truncated: Bool
    }

    /// Smallest size a legend is drawn at, in points.
    static let floor: CGFloat = 6

    /// Share of the available width a fit may use; the rest absorbs the gap between `NSFont` and SwiftUI measurement.
    private static let widthMargin: CGFloat = 0.96
    /// Lowest size as a share of the base size, before the floor applies.
    private static let shrinkRatio: CGFloat = 0.7

    /// Full text at base; else shrunk to no less than `lowest`; else the short form under the same rule;
    /// else the full text at `lowest`, truncated. A base below the floor is raised to it.
    static func fit(_ text: String, width: CGFloat, base: CGFloat) -> Result {
        let base = max(base, floor)
        let lowest = max(floor, shrinkRatio * base)
        let available = width * widthMargin
        if let size = fittingSize(text, available: available, base: base, lowest: lowest) {
            return Result(text: text, size: size, truncated: false)
        }
        if let short = LegendAbbreviations.short(for: text),
           let size = fittingSize(short, available: available, base: base, lowest: lowest) {
            return Result(text: short, size: size, truncated: false)
        }
        return Result(text: text, size: lowest, truncated: true)
    }

    /// Fits each line of a multi-line legend on its own, so only the longest line shrinks.
    static func lines(_ text: String, width: CGFloat, base: CGFloat) -> [Result] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map {
            fit(String($0), width: width, base: base)
        }
    }

    /// `base` if the text fits at it; else the size that makes it exactly fit, when that is at least `lowest`.
    /// Text width is close to linear in point size, so one proportional step is enough.
    private static func fittingSize(_ text: String, available: CGFloat, base: CGFloat, lowest: CGFloat) -> CGFloat? {
        let width = measure(text, size: base)
        if width <= available { return base }
        let size = base * available / width
        return size >= lowest ? size : nil
    }

    /// Width of `text` in the cap font: system, rounded design, medium weight.
    private static func measure(_ text: String, size: CGFloat) -> CGFloat {
        let system = NSFont.systemFont(ofSize: size, weight: .medium)
        let font = system.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? system
        return (text as NSString).size(withAttributes: [.font: font]).width
    }
}
