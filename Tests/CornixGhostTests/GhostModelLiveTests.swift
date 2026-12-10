import Combine
import Foundation
import Testing
@testable import CornixGhost

/// Live fields of `GhostModel`: the mode, and one press state per matrix position that only changes when its key does.
@MainActor
@Suite struct GhostModelLiveTests {
    private func makeModel() -> GhostModel {
        let name = "GhostModelLiveTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let model = GhostModel(settings: Settings(defaults: defaults))
        model.layout = Self.layout()
        return model
    }

    /// Four keys at (0,0), (0,1), (1,1), (1,2).
    nonisolated static func layout(uid: String = "u") -> VialLayout {
        VialLayout(uid: uid, name: "", firmware: "", rows: 2, cols: 3,
                   keymap: [[[0x14, 0x1A, 0x08], [0x00, 0x04, 0x16]]],
                   customKeycodes: [], kle: Data(#"[["0,0","0,1"],["1,1","1,2"]]"#.utf8))
    }

    private let a = MatrixPosition(row: 1, col: 1)
    private let s = MatrixPosition(row: 1, col: 2)

    /// Counts `objectWillChange` of every press state and of the model.
    private final class Counter {
        var perState: [MatrixPosition: Int] = [:]
        var model = 0
        private var bag = Set<AnyCancellable>()
        init(_ ghost: GhostModel) {
            for (position, state) in ghost.pressStates {
                state.objectWillChange.sink { [unowned self] in self.perState[position, default: 0] += 1 }.store(in: &bag)
            }
            ghost.objectWillChange.sink { [unowned self] in self.model += 1 }.store(in: &bag)
        }
        var total: Int { perState.values.reduce(0, +) }
    }

    @Test func onePressStatePerMatrixPositionInKeyOrder() {
        let model = makeModel()
        #expect(Set(model.pressStates.keys) == [MatrixPosition(row: 0, col: 0), MatrixPosition(row: 0, col: 1), a, s])
        #expect(model.keyPressStates.count == model.keys.count)
        for (key, state) in zip(model.keys, model.keyPressStates) {
            #expect(model.pressStates[MatrixPosition(row: key.row, col: key.col)] === state)
        }
    }

    @Test func applySetsLiveMode() {
        let model = makeModel()
        model.apply(.unlocking(keys: [a, s], remaining: 6))
        #expect(model.liveMode == .unlocking(keys: [a, s], remaining: 6))
        model.apply(.live)
        #expect(model.liveMode == .live)
        model.apply(.cached)
        #expect(model.liveMode == .cached)
    }

    @Test func oneKeyPressChangesExactlyOnePressState() {
        let model = makeModel()
        model.apply(.live)
        let counter = Counter(model)
        model.apply(.keys(pressed: [a]))
        #expect(model.pressStates[a]?.pressed == true)
        #expect(counter.perState == [a: 1])
        #expect(counter.model == 0)
    }

    @Test func releaseClearsOnlyThatKey() {
        let model = makeModel()
        model.apply(.keys(pressed: [a, s]))
        let counter = Counter(model)
        model.apply(.keys(pressed: [s]))
        #expect(model.pressStates[a]?.pressed == false)
        #expect(model.pressStates[s]?.pressed == true)
        #expect(counter.perState == [a: 1])
    }

    @Test func liveWithNoKeysMovingNotifiesNothing() {
        let model = makeModel()
        model.apply(.live)
        model.apply(.keys(pressed: [a]))
        let counter = Counter(model)
        model.apply(.keys(pressed: [a]))
        model.apply(.live)
        #expect(counter.total == 0)
        #expect(counter.model == 0)
    }

    @Test func countdownDoesNotInvalidateTheGhost() {
        let model = makeModel()
        let counter = Counter(model)
        for remaining in [3, 2, 1, 2] { model.apply(.unlocking(keys: [a, s], remaining: remaining)) }
        model.apply(.live)
        #expect(counter.model == 0)
        #expect(counter.total == 0)
    }

    @Test func unknownPositionsAreIgnored() {
        let model = makeModel()
        let counter = Counter(model)
        model.apply(.keys(pressed: [MatrixPosition(row: 7, col: 6)]))
        #expect(counter.total == 0)
    }

    @Test func cachedClearsHighlights() {
        let model = makeModel()
        model.apply(.keys(pressed: [a, s]))
        model.apply(.cached)
        #expect(model.pressStates.values.allSatisfy { !$0.pressed })
        // The next diff starts from an empty set again.
        let counter = Counter(model)
        model.apply(.keys(pressed: [a]))
        #expect(counter.perState == [a: 1])
    }

    @Test func layoutReplacementRebuildsAndClears() {
        let model = makeModel()
        model.apply(.keys(pressed: [a]))
        let old = model.pressStates[a]
        model.layout = Self.layout(uid: "other")
        #expect(model.pressStates[a] !== old)
        #expect(model.pressStates.values.allSatisfy { !$0.pressed })
        model.layout = nil
        #expect(model.pressStates.isEmpty && model.keyPressStates.isEmpty)
    }
    /// The press state is compared by identity: a press changes the state's value, not the key view's inputs.
    @Test func keyViewEqualityComparesPressStateByIdentity() {
        let model = makeModel()
        let key = model.keys[0], resolved = model.resolvedKeys[0]
        let state = model.keyPressStates[0]
        let view = KeyView(key: key, resolved: resolved, unit: 34, pressState: state)
        state.pressed = true
        #expect(view == KeyView(key: key, resolved: resolved, unit: 34, pressState: state))
        #expect(view != KeyView(key: key, resolved: resolved, unit: 34, pressState: KeyPressState()))
        #expect(view != KeyView(key: key, resolved: resolved, unit: 34))
        #expect(view != KeyView(key: key, resolved: resolved, unit: 35, pressState: state))
    }
}
