import Combine
import Foundation
import Testing
@testable import CornixGhost

/// `KeyPressState` stores press, release and pulse times and notifies once per update.
@Suite struct KeyPressStateTests {
    private func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }

    /// Counts `objectWillChange` of one state.
    private func counter(_ state: KeyPressState) -> (count: () -> Int, bag: Set<AnyCancellable>) {
        var count = 0
        var bag = Set<AnyCancellable>()
        state.objectWillChange.sink { count += 1 }.store(in: &bag)
        return ({ count }, bag)
    }

    @Test func pressRecordsPressedAt() {
        let state = KeyPressState()
        state.press(at: 1.5)
        #expect(state.pressed)
        #expect(state.pressedAt == 1.5)
        #expect(state.releasedAt == nil)
    }

    @Test func releaseStartsFade() {
        let state = KeyPressState()
        state.press(at: 0)
        state.release(at: 0.2)
        #expect(!state.pressed)
        #expect(state.releasedAt == 0.2)
    }

    @Test func releaseLevelIsReachedLevel() {
        let state = KeyPressState()
        state.press(at: 0)
        state.release(at: 0.3)
        #expect(near(state.releaseLevel, KeyGlow.level(held: 0.3)))
        #expect(state.releaseLevel < 1.0)
    }

    @Test func rePressRestartsAtBase() {
        let state = KeyPressState()
        state.press(at: 0)
        state.release(at: 0.3)
        state.press(at: 0.4)
        #expect(state.pressed)
        #expect(state.pressedAt == 0.4)
        #expect(state.releasedAt == nil)
    }

    @Test func resetClearsEverything() {
        let state = KeyPressState()
        state.press(at: 0)
        state.release(at: 0.2)
        state.addPulses([Pulse(start: 0.5, strength: 0.3)])
        state.reset()
        #expect(!state.pressed)
        #expect(state.pressedAt == nil)
        #expect(state.releasedAt == nil)
        #expect(state.releaseLevel == 0)
        #expect(state.pulses.isEmpty)
    }

    @Test func addPulsesKeepsNewestFour() {
        let state = KeyPressState()
        state.addPulses((0..<5).map { Pulse(start: Double($0), strength: 0.5) })
        #expect(state.pulses.map(\.start) == [1, 2, 3, 4])
    }

    @Test func eachUpdateNotifiesOnce() {
        let state = KeyPressState()
        let (count, bag) = counter(state)
        _ = bag
        state.press(at: 0)
        #expect(count() == 1)
        state.release(at: 0.1)
        #expect(count() == 2)
        state.addPulses([Pulse(start: 0.3, strength: 0.5)])
        #expect(count() == 3)
        state.reset()
        #expect(count() == 4)
    }
}
