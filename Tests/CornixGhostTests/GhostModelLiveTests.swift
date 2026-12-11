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
        let settings = Settings(defaults: defaults)
        // Ripples off: the position-count tests below assume that only the pressed key is notified.
        settings.ripples = false
        let model = GhostModel(settings: settings)
        model.layout = Self.layout()
        return model
    }

    /// Four keys at (0,0), (0,1), (1,1), (1,2).
    nonisolated static func layout(uid: String = "u") -> VialLayout {
        VialLayout(uid: uid, name: "", firmware: "", rows: 2, cols: 3,
                   keymap: [[[0x14, 0x1A, 0x08], [0x00, 0x04, 0x16]]],
                   customKeycodes: [], kle: Data(#"[["0,0","0,1"],["1,1","1,2"]]"#.utf8))
    }

    /// Four 1-unit keys in one row, centres at x 0.5, 2.6, 4.5 and 5.5 (y 0.5). The pressed key is the first;
    /// the others are 2.1, 4 and 5 units from it.
    nonisolated static let rippleLayout = VialLayout(
        uid: "ripple", name: "", firmware: "", rows: 1, cols: 4,
        keymap: [[[0x04, 0x04, 0x04, 0x04]]], customKeycodes: [],
        kle: Data(#"[[{"x":0},"0,0",{"x":1.1},"0,1",{"x":0.9},"0,2",{"x":0},"0,3"]]"#.utf8))

    private let rippleP = MatrixPosition(row: 0, col: 0)
    private let rippleN1 = MatrixPosition(row: 0, col: 1)
    private let rippleFour = MatrixPosition(row: 0, col: 2)
    private let rippleFive = MatrixPosition(row: 0, col: 3)

    /// A live model on `rippleLayout` with a fake clock; Ripples on unless `ripples` is false.
    private func rippleModel(clock: Clock, ripples: Bool = true) -> (GhostModel, Settings) {
        let name = "GhostModelLiveTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let settings = Settings(defaults: defaults)
        settings.ripples = ripples
        let model = GhostModel(settings: settings, now: { clock.now })
        model.layout = Self.rippleLayout
        model.apply(.live)
        return (model, settings)
    }

    private let a = MatrixPosition(row: 1, col: 1)
    private let s = MatrixPosition(row: 1, col: 2)

    /// Counts `objectWillChange` of every press state and of the model.
    @MainActor private final class Counter {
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

    /// Counts changes of `model.activity.anyHeld` after the initial value.
    @MainActor private final class ActivityCounter {
        var changes = 0
        private var bag = Set<AnyCancellable>()
        init(_ ghost: GhostModel) {
            ghost.activity.$anyHeld.dropFirst().sink { [unowned self] _ in changes += 1 }.store(in: &bag)
        }
    }

    @Test func anyHeldChangesOnFirstPressAndLastRelease() {
        let model = makeModel()
        let activity = ActivityCounter(model)
        model.apply(.keys(pressed: [a]))
        model.apply(.keys(pressed: []))
        #expect(activity.changes == 2)
        #expect(model.activity.anyHeld == false)
    }

    @Test func secondKeyWhileHeldDoesNotChangeAnyHeld() {
        let model = makeModel()
        model.apply(.keys(pressed: [a]))
        let activity = ActivityCounter(model)
        let counter = Counter(model)
        model.apply(.keys(pressed: [a, s]))
        #expect(activity.changes == 0)
        #expect(counter.model == 0)
    }

    @Test func cachedResetsAnyHeld() {
        let model = makeModel()
        model.apply(.keys(pressed: [a]))
        let activity = ActivityCounter(model)
        model.apply(.cached)
        #expect(model.activity.anyHeld == false)
        #expect(activity.changes == 1)
    }

    @Test func renamingLayerUpdatesCaptions() {
        let name = "GhostModelLiveTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let settings = Settings(defaults: defaults)
        let model = GhostModel(settings: settings)
        model.layout = VialLayout(uid: "u", name: "", firmware: "", rows: 1, cols: 2,
                                  keymap: [[[0x5221, 0x14]], [[0x0001, 0x0001]]], customKeycodes: [],
                                  kle: Data(#"[["0,0","0,1"]]"#.utf8))
        #expect(model.resolvedKeys.map(\.caption) == ["Layer 1", nil])
        let q = model.resolvedKeys[1]
        settings.layerNames = ["1": "Nav"]
        #expect(model.resolvedKeys.map(\.caption) == ["Nav", nil])
        #expect(model.resolvedKeys[1] == q)
        settings.layerNames = [:]
        #expect(model.resolvedKeys.map(\.caption) == ["Layer 1", nil])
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

    @Test func pressStampsTimesFromClock() {
        let clock = Clock()
        let (model, _) = rippleModel(clock: clock)
        clock.now += .milliseconds(1500)
        model.apply(.keys(pressed: [rippleP]))
        let state = try? #require(model.pressStates[rippleP])
        #expect(state?.pressedAt == 1.5)
        clock.now += .milliseconds(250)
        model.apply(.keys(pressed: []))
        #expect(state?.releasedAt == 1.75)
        #expect(state?.pressed == false)
    }

    @Test func pulseStartsAfterDistanceDelay() {
        let clock = Clock()
        let (model, _) = rippleModel(clock: clock)
        model.apply(.keys(pressed: [rippleP]))
        let press = model.glowNow
        let neighbour = try? #require(model.pressStates[rippleN1])
        #expect(neighbour?.pulses.count == 1)
        #expect(abs((neighbour?.pulses.first?.start ?? 0) - (press + 0.3)) < 1e-9)
        #expect(model.pressStates[rippleP]?.pulses.isEmpty == true)
    }

    @Test func reachBoundaryInclusive() {
        let clock = Clock()
        let (model, _) = rippleModel(clock: clock)
        model.apply(.keys(pressed: [rippleP]))
        #expect(model.pressStates[rippleFour]?.pulses.count == 1)
        #expect(model.pressStates[rippleFive]?.pulses.isEmpty == true)
    }

    @Test func ripplesOffSendsNoPulse() {
        let clock = Clock()
        let (model, _) = rippleModel(clock: clock, ripples: false)
        let counter = Counter(model)
        model.apply(.keys(pressed: [rippleP]))
        #expect(model.pressStates.values.allSatisfy { $0.pulses.isEmpty })
        #expect(counter.perState == [rippleP: 1])
    }

    @Test func ripplesOffDropsInFlightPulses() {
        let clock = Clock()
        let (model, settings) = rippleModel(clock: clock)
        model.apply(.keys(pressed: [rippleP]))
        #expect(model.pressStates[rippleN1]?.pulses.count == 1)
        settings.ripples = false
        #expect(model.pressStates.values.allSatisfy { $0.pulses.isEmpty })
        model.apply(.keys(pressed: []))
        let counter = Counter(model)
        model.apply(.keys(pressed: [rippleFour]))
        #expect(counter.perState == [rippleFour: 1])
    }

    @Test func neighbourNotifiedOnceForPulses() {
        let clock = Clock()
        let (model, _) = rippleModel(clock: clock)
        let counter = Counter(model)
        model.apply(.keys(pressed: [rippleP]))
        #expect(counter.perState[rippleN1] == 1)
        #expect(counter.perState[rippleFour] == 1)
        #expect(counter.perState[rippleP] == 1)
        #expect(counter.perState[rippleFive] == nil)
    }

    @Test func pulsesCappedAtFour() {
        let clock = Clock()
        let (model, _) = rippleModel(clock: clock)
        var starts: [TimeInterval] = []
        for _ in 0..<5 {
            model.apply(.keys(pressed: [rippleP]))
            starts.append(model.glowNow + 0.3)
            model.apply(.keys(pressed: []))
            clock.now += .milliseconds(100)
        }
        let pulses = model.pressStates[rippleN1]?.pulses ?? []
        #expect(pulses.count == 4)
        for (pulse, start) in zip(pulses, starts.suffix(4)) {
            #expect(abs(pulse.start - start) < 1e-9)
        }
    }

    @Test func resetDropsGlowAndPulses() {
        let clock = Clock()
        let (model, _) = rippleModel(clock: clock)
        model.apply(.keys(pressed: [rippleP]))
        model.apply(.cached)
        let held = model.pressStates[rippleP]
        #expect(held?.pressed == false)
        #expect(held?.releasedAt == nil)
        #expect(held?.pressedAt == nil)
        #expect(model.pressStates.values.allSatisfy { $0.pulses.isEmpty })
        model.apply(.live)
        model.apply(.keys(pressed: [rippleP]))
        let old = Array(model.pressStates.values)
        model.layout = Self.rippleLayout
        #expect(old.allSatisfy { $0.pulses.isEmpty && $0.pressedAt == nil && !$0.pressed })
    }

    /// Equality is content-based: neither a press nor the press state object changes a key's inputs.
    @Test func keyViewEqualityIsContentBased() {
        let model = makeModel()
        let key = model.keys[0], resolved = model.resolvedKeys[0]
        let view = KeyView(key: key, resolved: resolved, unit: 34)
        model.keyPressStates[0].press(at: 0)
        #expect(view == KeyView(key: key, resolved: resolved, unit: 34))
        #expect(view != KeyView(key: key, resolved: resolved, unit: 35))
        var other = resolved
        other.dimmed.toggle()
        #expect(view != KeyView(key: key, resolved: other, unit: 34))
    }

    // MARK: Layer tracking on the fixture

    private final class Clock { var now = ContinuousClock.now }

    private func fixtureModel(sleeper: ManualSleeper? = nil, clock: Clock = Clock()) throws -> GhostModel {
        let name = "GhostModelLiveTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let model = GhostModel(settings: Settings(defaults: defaults), now: { clock.now },
                               sleep: { duration in
                                   if let sleeper { try await sleeper.sleep(duration) } else { try await Task.sleep(for: duration) }
                               })
        model.layout = try VialLayout.decode(definition: try Fixtures.definition(), keymap: try Fixtures.keymap(),
                                             uid: Fixtures.uid)
        model.apply(.live)
        return model
    }

    private let mo1 = MatrixPosition(row: 3, col: 4)
    private let mo3 = MatrixPosition(row: 3, col: 3)
    private let q = MatrixPosition(row: 0, col: 1)
    private let trns = MatrixPosition(row: 3, col: 0)

    private func resolved(_ model: GhostModel, _ position: MatrixPosition) -> ResolvedKey? {
        model.keys.firstIndex { $0.row == position.row && $0.col == position.col }.map { model.resolvedKeys[$0] }
    }

    @Test func layerFollowsMO() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        #expect(model.layerIndex == 1)
        #expect(resolved(model, q)?.text == KeycodeLegends.legend(for: 0x021F, custom: []).text)
        model.apply(.keys(pressed: []))
        #expect(model.layerIndex == 0)
    }

    @Test func heldKeyKeepsLegend() throws {
        let model = try fixtureModel()
        let base = resolved(model, q)
        model.apply(.keys(pressed: [mo1]))
        #expect(resolved(model, q) != base)
        model.apply(.keys(pressed: [mo1, q]))
        let held = resolved(model, q)
        model.apply(.keys(pressed: [q]))
        #expect(model.layerIndex == 0)
        #expect(resolved(model, q) == held)
        model.apply(.keys(pressed: []))
        #expect(resolved(model, q) == base)
    }

    @Test func fixtureTransparentDimmed() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        let key = try #require(resolved(model, trns))
        #expect(key.dimmed)
    }

    @Test func onlyChangedKeysDifferOnHeldChange() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        let before = model.resolvedKeys
        model.apply(.keys(pressed: [mo1, q]))
        #expect(model.resolvedKeys == before)
        model.apply(.keys(pressed: [q]))
        let changed = zip(before, model.resolvedKeys).filter { $0 != $1 }.count
        #expect(changed > 0)
        #expect(changed < before.count)
    }

    @Test func noTimerWithoutLayerTap() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1, q]))
        model.apply(.keys(pressed: []))
        #expect(!model.isHoldTimerPending)
    }

    /// LT(1) on (0,1) of a copy of the fixture layout; `LT(1, KC_A)` = 0x4104.
    private func layerTapModel(sleeper: ManualSleeper, clock: Clock) throws -> GhostModel {
        let model = try fixtureModel(sleeper: sleeper, clock: clock)
        let base = try #require(model.layout)
        var keymap = base.keymap
        keymap[0][0][1] = 0x4104
        model.layout = VialLayout(uid: base.uid, name: base.name, firmware: base.firmware, rows: base.rows,
                                  cols: base.cols, keymap: keymap, customKeycodes: base.customKeycodes, kle: base.kle)
        return model
    }

    @Test func holdTimerAppliesLayer() async throws {
        let sleeper = ManualSleeper(), clock = Clock()
        let model = try layerTapModel(sleeper: sleeper, clock: clock)
        model.apply(.keys(pressed: [q]))
        await sleeper.settle()
        #expect(model.isHoldTimerPending)
        #expect(model.layerIndex == 0)
        clock.now += .milliseconds(200)
        await sleeper.wake()
        #expect(model.layerIndex == 1)
        #expect(!model.isHoldTimerPending)
    }

    @Test func releaseCancelsTimer() async throws {
        let sleeper = ManualSleeper(), clock = Clock()
        let model = try layerTapModel(sleeper: sleeper, clock: clock)
        model.apply(.keys(pressed: [q]))
        await sleeper.settle()
        model.apply(.keys(pressed: []))
        #expect(!model.isHoldTimerPending)
        clock.now += .milliseconds(300)
        await sleeper.wake()
        #expect(model.layerIndex == 0)
    }

    @Test func resetWhileLive() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        model.resetLayer()
        #expect(model.layerIndex == 0)
    }

    @Test func resetWithHeldKey() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        model.resetLayer()
        model.apply(.keys(pressed: [mo1]))
        #expect(model.layerIndex == 0)
        model.apply(.keys(pressed: []))
        model.apply(.keys(pressed: [mo1]))
        #expect(model.layerIndex == 1)
    }

    @Test func resumeWithHeldKey() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        model.apply(.cached)
        model.apply(.live)
        model.apply(.keys(pressed: [mo1]))
        #expect(model.layerIndex == 1)
    }

    @Test func liveStopResetsTracker() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        model.apply(.cached)
        #expect(model.layerIndex == 0)
        model.apply(.live)
        model.apply(.keys(pressed: []))
        model.apply(.keys(pressed: [q]))
        #expect(model.layerIndex == 0)
    }

    @Test func pauseResetsTracker() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        model.apply(.unlocking(keys: [], remaining: nil))
        #expect(model.layerIndex == 0)
        #expect(resolved(model, q) == LayerResolver.resolve(layout: model.layout!, layer: 0, row: 0, col: 1, layerName: model.layerName(for:)))
    }

    @Test func layoutChangeWhileLiveCancelsHoldAndResetsTracker() async throws {
        let sleeper = ManualSleeper(), clock = Clock()
        let model = try layerTapModel(sleeper: sleeper, clock: clock)
        model.apply(.keys(pressed: [q]))
        await sleeper.settle()
        #expect(model.isHoldTimerPending)
        let base = try #require(model.layout)
        model.layout = base
        #expect(!model.isHoldTimerPending)
        #expect(model.layerIndex == 0)
        clock.now += .milliseconds(300)
        await sleeper.wake()
        #expect(model.layerIndex == 0)
    }

    @Test func cachedStopCancelsHoldTimer() async throws {
        let sleeper = ManualSleeper(), clock = Clock()
        let model = try layerTapModel(sleeper: sleeper, clock: clock)
        model.apply(.keys(pressed: [q]))
        await sleeper.settle()
        #expect(model.isHoldTimerPending)
        model.apply(.cached)
        #expect(!model.isHoldTimerPending)
        clock.now += .milliseconds(300)
        await sleeper.wake()
        #expect(model.layerIndex == 0)
    }

    @Test func stepIgnoredWhileLive() throws {
        let model = try fixtureModel()
        model.apply(.keys(pressed: [mo1]))
        model.step(by: 1)
        #expect(model.layerIndex == 1)
        model.apply(.cached)
        model.step(by: 1)
        #expect(model.layerIndex == 1)
    }
}
