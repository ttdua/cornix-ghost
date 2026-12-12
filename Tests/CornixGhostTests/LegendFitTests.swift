import AppKit
import Testing
@testable import CornixGhost

@Suite struct LegendFitTests {
    /// Available width of a 1u key at unit 20 (scale 0.6), after the 0.18u inset.
    private static let narrowWidth: CGFloat = 20 - 0.18 * 20

    /// Independent oracle for the cap font width: system, rounded design, medium weight.
    private static func oracleWidth(_ text: String, size: CGFloat) -> CGFloat {
        let system = NSFont.systemFont(ofSize: size, weight: .medium)
        let font = system.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? system
        return (text as NSString).size(withAttributes: [.font: font]).width
    }

    @Test func floorAtSmallScale() {
        // Base 0.26 * 20 = 5.2 is clamped to the floor; nothing may come out below 6.
        #expect(LegendFit.fit("Q", width: 100, base: 5.2).size == 6)
        // Too long at the floor, so the short form is used at exactly 6 pt, not truncated.
        let result = LegendFit.fit("Brightness Up", width: Self.narrowWidth, base: 5.2)
        #expect(result == LegendFit.Result(text: "BrUp", size: 6, truncated: false))
    }

    @Test func shrinksToFit() {
        // Overflows at base 12 but fits at a size between the lowest (8.4) and the base.
        let text = "Qwertyuiopasdf"
        let widthAtBase = Self.oracleWidth(text, size: 12)
        let width = widthAtBase * 0.9 / 0.98
        let result = LegendFit.fit(text, width: width, base: 12)
        #expect(result.text == text)
        #expect(!result.truncated)
        #expect(result.size > 8.4 && result.size < 12)
        #expect(Self.oracleWidth(text, size: result.size) <= width * 0.98)
    }

    @Test func widthMarginIsNinetyEightPercent() {
        // Measured width 0.97 * w: over the old 0.96 margin, within the 0.98 margin, so the base size is kept.
        let text = "Qwertyuiopasdf"
        let width = Self.oracleWidth(text, size: 12) / 0.97
        #expect(LegendFit.fit(text, width: width, base: 12) == LegendFit.Result(text: text, size: 12, truncated: false))
    }

    @Test func wordFitsAtScaleSixWithoutTruncation() {
        // Caption of an icon-first chord: 0.15 * unit (unit 20) base 3, raised to the 6 pt floor.
        let result = LegendFit.fit("Word", width: Self.narrowWidth, base: 3)
        #expect(result == LegendFit.Result(text: "Word", size: 6, truncated: false))
    }

    @Test func fitsAtBase() {
        #expect(LegendFit.fit("Q", width: 100, base: 12) == LegendFit.Result(text: "Q", size: 12, truncated: false))
    }

    @Test func shortFormWhenOverflowing() {
        // At base 12 the full name cannot fit even at the lowest size (8.4); its short form can.
        let result = LegendFit.fit("Print Screen", width: 30, base: 12)
        #expect(result.text == "PrtSc")
        #expect(!result.truncated)
        #expect(result.size >= 8.4)
    }

    @Test func truncatesWithoutShortForm() {
        let text = "Qwertyuiopasdfghjkl"
        let result = LegendFit.fit(text, width: 10, base: 12)
        #expect(result.text == text)
        #expect(result.truncated)
        #expect(abs(result.size - 8.4) < 0.01)
    }

    @Test func perLineSizing() {
        let lines = LegendFit.lines("Q\nQwertyuiopasdfghjkl", width: 60, base: 12)
        #expect(lines.count == 2)
        #expect(lines[0].size == 12)
        #expect(lines[1].size < 12)
    }
}
