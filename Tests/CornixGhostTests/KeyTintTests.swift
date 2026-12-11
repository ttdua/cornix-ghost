import Testing
@testable import CornixGhost

struct KeyTintTests {
    private func key(dimmed: Bool = false, tintLayer: Int? = nil, ownLayer: Int? = nil) -> ResolvedKey {
        ResolvedKey(face: .text("Q"), caption: nil, dimmed: dimmed, tintLayer: tintLayer, ownLayer: ownLayer, isFallback: false)
    }

    @Test func layerKeyTintsToTarget() {
        #expect(KeyView.tint(for: key(tintLayer: 2, ownLayer: 1)) == 2)
    }

    @Test func ownAssignmentTintsShownLayer() {
        #expect(KeyView.tint(for: key(ownLayer: 1)) == 1)
    }

    @Test func transparentKeyUncoloured() {
        #expect(KeyView.tint(for: key(dimmed: true, tintLayer: 2, ownLayer: 1)) == nil)
        #expect(KeyView.tint(for: key()) == nil)
    }
}
