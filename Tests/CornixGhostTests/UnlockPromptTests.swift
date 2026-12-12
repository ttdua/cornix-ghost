import Foundation
import Testing
@testable import CornixGhost

@Suite struct UnlockPromptTests {
    private let a = MatrixPosition(row: 1, col: 1)
    private let s = MatrixPosition(row: 1, col: 2)

    @Test func legendsFromLayerZero() {
        #expect(UnlockPrompt.text(keys: [a, s], layout: GhostModelLiveTests.layout()) == "Hold A + S")
    }

    @Test func missingLegendFallsBackToRowCol() {
        // (1,0) is KC_NO (empty legend); (5,5) is outside the keymap.
        let keys = [MatrixPosition(row: 1, col: 0), a, MatrixPosition(row: 5, col: 5)]
        #expect(UnlockPrompt.text(keys: keys, layout: GhostModelLiveTests.layout()) == "Hold 1,0 + A + 5,5")
    }

    @Test func iconKeyReadsAsItsLabel() {
        // 0x2C is KC_SPC, 0xE1 is left Shift: both are icon faces.
        let layout = VialLayout(uid: "u", name: "", firmware: "", rows: 1, cols: 2,
                                keymap: [[[0x2C, 0xE1]]], customKeycodes: [], kle: Data("[]".utf8))
        let keys = [MatrixPosition(row: 0, col: 0), MatrixPosition(row: 0, col: 1)]
        #expect(UnlockPrompt.text(keys: keys, layout: layout) == "Hold Space + Shift")
    }

    @Test func momentaryLayerKeyFallsBackToRowCol() {
        // 0x5221 is MO(1): its face is empty, so the prompt reads its position.
        let layout = VialLayout(uid: "u", name: "", firmware: "", rows: 1, cols: 2,
                                keymap: [[[0x5221, 0x14]]], customKeycodes: [], kle: Data("[]".utf8))
        let keys = [MatrixPosition(row: 0, col: 0), MatrixPosition(row: 0, col: 1)]
        #expect(UnlockPrompt.text(keys: keys, layout: layout) == "Hold 0,0 + Q")
    }

    @Test func noLayoutShowsRowCol() {
        #expect(UnlockPrompt.text(keys: [a, s], layout: nil) == "Hold 1,1 + 1,2")
    }

    @MainActor
    @Test func stateFollowsTheFlow() {
        let state = UnlockPromptState()
        state.apply(.unlocking(keys: [a, s], remaining: nil))
        #expect(state.isUnlocking && state.keys == [a, s] && state.remaining == nil)
        state.apply(.unlocking(keys: [a, s], remaining: 5))
        #expect(state.remaining == 5)
        state.apply(.keys(pressed: [a]))
        #expect(state.isUnlocking)
        state.apply(.live)
        #expect(!state.isUnlocking && state.keys.isEmpty && state.remaining == nil)
        state.apply(.unlocking(keys: [a], remaining: 3))
        state.apply(.cached)
        #expect(!state.isUnlocking)
    }
}
