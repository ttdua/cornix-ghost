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

    @Test func pulseIgnoresHeldLayerTarget() {
        let key = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
        let style = GlowStyle(colorMode: .rainbow, shownLayer: 1, boardWidth: 10)
        #expect(style.pulseColor(for: key, origin: .zero) == style.color(for: key, tintLayer: nil, origin: .zero))
        #expect(style.pulseColor(for: key, origin: .zero) != style.color(for: key, tintLayer: 3, origin: .zero))
    }

    @Test func nonLayerKeyUsesShownLayer() {
        #expect(KeyGlowColor.layer(held: nil, shown: 2) == 2)
    }
}
