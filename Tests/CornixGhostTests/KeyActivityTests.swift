import Combine
import Testing
@testable import CornixGhost

@Suite struct KeyActivityTests {
    /// Records each value `anyHeld` publishes after the initial one.
    private final class Recorder {
        var values: [Bool] = []
        private var bag = Set<AnyCancellable>()
        init(_ activity: KeyActivity) {
            activity.$anyHeld.dropFirst().sink { [unowned self] in values.append($0) }.store(in: &bag)
        }
    }

    /// Counts `objectWillChange` of the activity signal.
    private final class WillChangeCounter {
        var count = 0
        private var bag = Set<AnyCancellable>()
        init(_ activity: KeyActivity) {
            activity.objectWillChange.sink { [unowned self] in count += 1 }.store(in: &bag)
        }
    }

    @Test func edges() {
        let activity = KeyActivity()
        let recorder = Recorder(activity)
        #expect(activity.anyHeld == false)

        activity.update(pressedCount: 1)
        #expect(activity.anyHeld == true)
        activity.update(pressedCount: 0)
        #expect(activity.anyHeld == false)
        activity.update(pressedCount: 0)

        #expect(recorder.values == [true, false])
    }

    @Test func secondKeyNoChange() {
        let activity = KeyActivity()
        activity.update(pressedCount: 1)
        let counter = WillChangeCounter(activity)

        activity.update(pressedCount: 2)
        activity.update(pressedCount: 1)

        #expect(counter.count == 0)
        #expect(activity.anyHeld == true)
    }

    @Test func resetClearsHeldAndNotifiesOnce() {
        let activity = KeyActivity()
        activity.update(pressedCount: 3)
        let recorder = Recorder(activity)

        activity.reset()
        activity.reset()

        #expect(activity.anyHeld == false)
        #expect(recorder.values == [false])
    }
}
