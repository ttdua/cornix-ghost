import Testing
@testable import CornixGhost

/// A sleep the test wakes by hand, and a clock it moves by hand.
@MainActor
final class ManualSleeper {
    private(set) var started: [Duration] = []
    private var waiters: [Int: CheckedContinuation<Void, Error>] = [:]
    private var nextID = 0
    var clock = ContinuousClock.now

    func sleep(_ duration: Duration) async throws {
        started.append(duration)
        let id = nextID
        nextID += 1
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { waiters[id] = $0 }
        } onCancel: {
            Task { @MainActor in self.waiters.removeValue(forKey: id)?.resume(throwing: CancellationError()) }
        }
    }

    /// Lets the pending task reach its sleep.
    func settle() async { for _ in 0..<20 { await Task.yield() } }

    func wake() async {
        let pending = waiters
        waiters = [:]
        pending.values.forEach { $0.resume() }
        await settle()
    }
}

@MainActor
@Suite struct LayerHoldTimerTests {
    private let sleeper = ManualSleeper()
    private var fired: FiredBox { box }
    private let box = FiredBox()

    final class FiredBox { var deadlines: [ContinuousClock.Instant] = [] }

    private func makeTimer() -> LayerHoldTimer {
        let sleeper = sleeper, box = box
        return LayerHoldTimer(now: { sleeper.clock },
                              sleep: { try await sleeper.sleep($0) },
                              fire: { box.deadlines.append($0) })
    }

    @Test func wakeCallsFireWithDeadline() async {
        let timer = makeTimer()
        let deadline = sleeper.clock + .milliseconds(200)
        timer.schedule(deadline: deadline)
        await sleeper.settle()
        #expect(timer.isPending)
        #expect(sleeper.started == [.milliseconds(200)])
        await sleeper.wake()
        #expect(fired.deadlines == [deadline])
        #expect(!timer.isPending)
    }

    @Test func nilCancels() async {
        let timer = makeTimer()
        timer.schedule(deadline: sleeper.clock + .milliseconds(200))
        await sleeper.settle()
        timer.schedule(deadline: nil)
        #expect(!timer.isPending)
        await sleeper.wake()
        #expect(fired.deadlines.isEmpty)
    }

    @Test func sameDeadlineKeepsOneTask() async {
        let timer = makeTimer()
        let deadline = sleeper.clock + .milliseconds(200)
        timer.schedule(deadline: deadline)
        timer.schedule(deadline: deadline)
        await sleeper.settle()
        #expect(sleeper.started.count == 1)
    }

    @Test func newDeadlineReplacesPending() async {
        let timer = makeTimer()
        timer.schedule(deadline: sleeper.clock + .milliseconds(200))
        await sleeper.settle()
        let later = sleeper.clock + .milliseconds(300)
        timer.schedule(deadline: later)
        await sleeper.settle()
        await sleeper.wake()
        #expect(fired.deadlines == [later])
    }
}
