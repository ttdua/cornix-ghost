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

@Suite struct UnlockHintSelectionTests {
    @Test func editHintsWinOverUnlockHint() {
        #expect(UnlockHint.shows(isUnlocking: true, isEditing: false))
        #expect(!UnlockHint.shows(isUnlocking: true, isEditing: true))
        #expect(!UnlockHint.shows(isUnlocking: false, isEditing: false))
    }
}
