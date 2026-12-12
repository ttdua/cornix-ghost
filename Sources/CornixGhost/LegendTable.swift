import Foundation

/// Data-driven legends for QMK special keycodes in `0x7000-0x7FFF` that `KeycodeLegends` does not resolve itself.
enum LegendTable {
    /// A keycode range and the legend builder for its codes; the builder receives the code.
    struct Row {
        let range: ClosedRange<UInt16>
        let make: (UInt16) -> Legend
    }

    static let rows: [Row] = [
        Row(range: 0x7C00...0x7C00) { _ in Legend(face: .text("Boot"), isDestructive: true) },
        Row(range: 0x7C03...0x7C03) { _ in Legend(face: .text("EEPR"), isDestructive: true) },
    ]

    /// Legend of the first row whose range contains `code`, or nil when no row claims it.
    static func legend(for code: UInt16) -> Legend? {
        rows.first { $0.range.contains(code) }.map { $0.make(code) }
    }
}
