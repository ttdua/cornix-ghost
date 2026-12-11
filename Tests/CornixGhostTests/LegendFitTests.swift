import AppKit
import Testing
@testable import CornixGhost

@Suite struct LegendFitTests {
    /// Available width of a 1u key at unit 20 (scale 0.6), after the 0.18u inset.
    private static let narrowWidth: CGFloat = 20 - 0.18 * 20

    @Test func floorAtSmallScale() {
        // Base 0.26 * 20 = 5.2 is clamped to the floor; nothing may come out below 6.
        #expect(LegendFit.fit("Q", width: 100, base: 5.2).size == 6)
        #expect(LegendFit.fit("Brightness Up", width: Self.narrowWidth, base: 5.2).size >= 6)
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
