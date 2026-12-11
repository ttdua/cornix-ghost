import Testing
@testable import CornixGhost

@Suite struct KeyGlowColorTests {
    @Test func hueStaticAndByPosition() {
        #expect(KeyGlowColor.hue(centerX: 0, boardWidth: 10) == 0)
        #expect(abs(KeyGlowColor.hue(centerX: 5, boardWidth: 10) - 0.425) < 1e-9)
        #expect(abs(KeyGlowColor.hue(centerX: 10, boardWidth: 10) - 0.85) < 1e-9)
        #expect(KeyGlowColor.hue(centerX: 3, boardWidth: 10) == KeyGlowColor.hue(centerX: 3, boardWidth: 10))
        #expect(KeyGlowColor.hue(centerX: 1, boardWidth: 0) == 0)
    }

    @Test func heldLayerKeyUsesTarget() {
        #expect(KeyGlowColor.layer(held: 3, shown: 1) == 3)
        #expect(KeyGlowColor.layer(held: 0, shown: 2) == 0)
    }

    @Test func nonLayerKeyUsesShownLayer() {
        #expect(KeyGlowColor.layer(held: nil, shown: 2) == 2)
    }
}
