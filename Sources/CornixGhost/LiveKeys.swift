import Foundation

enum LiveEvent: Equatable, Sendable {
    case unlocking(keys: [MatrixPosition], remaining: Int?)
    case live
    case cached
    case keys(pressed: Set<MatrixPosition>)
}

/// Unlock flow and live key polling for one connected keyboard. Events come out of `events` in order,
/// so `.keys` can never overtake `.cached`. All HID work runs off the main thread.
///
/// Every method that awaits can interleave with others (actor reentrancy). `epoch` changes in `lock()` and
/// `stop()` before their first await, so a status read that returns afterwards knows it is stale and does nothing.
/// `suspended` is independent of the mode: the flow or entry check that finishes while suspended parks in
/// `.suspended` instead of polling.
actor LiveKeys {
    private enum Mode { case cached, unlocking, live, suspended }

    nonisolated let events: AsyncStream<LiveEvent>
    /// Why live mode last ended on its own (`.locked`, `.failed`) or by request (`.stopped`); nil while live.
    private(set) var lastEnd: LiveEnd?

    private let client: VialClient
    private let rows: Int
    private let cols: Int
    private let interval: Duration
    private let statusInterval: Duration
    private let clock: LiveClock
    private let continuation: AsyncStream<LiveEvent>.Continuation

    private var mode = Mode.cached
    private var suspended = false
    private var finished = false
    private var closing = false
    private var lockTask: Task<Bool, Never>?
    private var epoch = 0
    private var flowTask: Task<Void, Never>?
    private var flowStop: StopSignal?
    private var loopTask: Task<Void, Never>?
    private var loopStop: StopSignal?
    private var generation = 0
    private var currentFlow: Int?
    private var currentLoop: Int?

    init(
        client: VialClient,
        rows: Int,
        cols: Int,
        transport: ConnectionKind,
        statusInterval: Duration = .seconds(1),
        clock: any Clock<Duration> = ContinuousClock()
    ) {
        self.client = client
        self.rows = rows
        self.cols = cols
        interval = LivePacing.minInterval(transport)
        self.statusInterval = statusInterval
        self.clock = clock.erased()
        (events, continuation) = AsyncStream.makeStream()
    }

    private var active: Bool { !finished && !closing }

    enum EntryResult: Equatable, Sendable {
        /// The keyboard was already unlocked and polling began (or parks, when suspended).
        case live
        /// The keyboard is locked: the unlock flow started by itself.
        case unlocking
        case cached
    }

    /// Connect-time entry: unlocked → live; locked and polling not suspended → starts the unlock flow itself
    /// (once, since it is only called on connect); a failed status read or a suspended keyboard stays cached.
    /// Returns what happened, so the caller knows a lock is owed without waiting for the event.
    @discardableResult
    func enterIfUnlocked() async -> EntryResult {
        await enter(startsFlow: true)
    }

    /// Recovery after a failed poll: like `enterIfUnlocked`, but a locked keyboard stays cached (never starts a flow).
    /// Returns whether it went live.
    func recoverIfUnlocked() async -> Bool {
        await enter(startsFlow: false) == .live
    }

    private func enter(startsFlow: Bool) async -> EntryResult {
        guard active, mode == .cached else { return .cached }
        let started = epoch
        do {
            let unlocked = try await client.unlockStatus().unlocked
            guard epoch == started, mode == .cached else { return .cached }
            if unlocked {
                goLive()
                return .live
            }
            if startsFlow, !suspended {
                startFlow()
                return .unlocking
            }
            continuation.yield(.cached)
        } catch {
            Log.debug("live status failed: \(error)")
            guard epoch == started, mode == .cached else { return .cached }
            lastEnd = .failed
            continuation.yield(.cached)
        }
        return .cached
    }

    /// Starts the unlock flow and returns at once; ignored unless cached. Returns whether it started.
    @discardableResult
    func beginUnlock() -> Bool {
        guard active, mode == .cached else { return false }
        startFlow()
        return true
    }

    private func startFlow() {
        mode = .unlocking
        generation += 1
        let id = generation
        let stop = StopSignal()
        let flow = UnlockFlow(client: client, clock: clock, stop: stop, emit: { [continuation] in continuation.yield($0) })
        currentFlow = id
        flowStop = stop
        flowTask = Task {
            let end = await flow.run()
            self.flowEnded(id, end)
        }
    }

    /// Internal: `lock()` and `stop()` end the flow with it. There is no user cancel.
    func cancelUnlock() async {
        guard mode == .unlocking, let task = flowTask else { return }
        flowStop?.stop()
        await task.value
    }

    /// Stops polling and clears the highlights; the device stays unlocked. Also holds back a flow or entry
    /// check that is still running, which then parks instead of polling.
    func suspend() async {
        guard !finished else { return }
        suspended = true
        guard active, mode == .live else { return }
        mode = .suspended
        await retireLoop()
    }

    /// Re-reads `FE 05`: still unlocked → polling resumes with an empty baseline, else cached.
    func resume() async {
        guard !finished else { return }
        suspended = false
        guard active, mode == .suspended else { return }
        let started = epoch
        // A suspend may still be stopping the loop; its clear must land before new keys can.
        await retireLoop()
        guard epoch == started, mode == .suspended, !suspended else { return }
        let unlocked: Bool
        do {
            unlocked = try await client.unlockStatus().unlocked
        } catch {
            Log.debug("live resume failed: \(error)")
            guard epoch == started, mode == .suspended, !suspended else { return }
            lastEnd = .failed
            becomeCached()
            return
        }
        guard epoch == started, mode == .suspended, !suspended else { return }
        if unlocked {
            mode = .live
            startLoop()
        } else {
            lastEnd = .locked
            becomeCached()
        }
    }

    /// Stops everything, waits for the request in flight, then sends `FE 08` (bounded by the client timeout).
    /// Returns false when `FE 08` failed, so the caller can keep the lock pending.
    /// Concurrent callers share one `FE 08` and its result.
    @discardableResult
    func lock() async -> Bool {
        if let pending = lockTask { return await pending.value }
        guard !finished else { return false }
        closing = true
        epoch += 1
        let task = Task { await self.performLock() }
        lockTask = task
        return await task.value
    }

    /// Quit only: like `lock()`, but cancels the poll loop and unlock flow so their request in flight is abandoned and
    /// `FE 08` is written after the gate's quarantine (at most 250 ms) instead of after that request's timeout.
    /// Other paths stop by flag, because the quarantine also delays every later request.
    @discardableResult
    func lockAbandoningRequest() async -> Bool {
        // The cancelled loop must not report its own end: `retireLoop` in `lock()` clears and `lock()` reports.
        currentLoop = nil
        loopTask?.cancel()
        flowTask?.cancel()
        return await lock()
    }

    private func performLock() async -> Bool {
        await cancelUnlock()
        await retireLoop()
        var succeeded = true
        do {
            try await client.lock()
        } catch {
            Log.debug("lock failed: \(error)")
            succeeded = false
        }
        lastEnd = succeeded ? .stopped : .failed
        closing = false
        lockTask = nil
        becomeCached()
        return succeeded
    }

    /// Ends live mode without locking and finishes `events`; every later call does nothing.
    func stop() async {
        guard !finished else { return }
        finished = true
        epoch += 1
        let wasBusy = mode != .cached
        await cancelUnlock()
        await retireLoop()
        if wasBusy { lastEnd = .stopped }
        mode = .cached
        continuation.finish()
    }

    // MARK: Internals

    /// Live mode begins: polls unless suspended, in which case it parks until `resume()`.
    private func goLive() {
        lastEnd = nil
        continuation.yield(.live)
        if suspended {
            mode = .suspended
        } else {
            mode = .live
            startLoop()
        }
    }

    private func becomeCached() {
        mode = .cached
        continuation.yield(.cached)
    }

    private func flowEnded(_ id: Int, _ end: UnlockFlow.End) {
        guard currentFlow == id else { return }
        currentFlow = nil
        flowTask = nil
        flowStop = nil
        // `lock()` and `stop()` report their own final state; a flow that races them must not go live.
        guard active else {
            mode = .cached
            return
        }
        switch end {
        case .unlocked: goLive()
        case .declined, .cancelled:
            lastEnd = .stopped
            becomeCached()
        case .failed:
            lastEnd = .failed
            becomeCached()
        }
    }

    private func startLoop() {
        generation += 1
        let id = generation
        let stop = StopSignal()
        let loop = PollLoop(
            client: client, rows: rows, cols: cols, interval: interval, statusInterval: statusInterval,
            clock: clock, stop: stop, publish: { [continuation] in continuation.yield(.keys(pressed: $0)) }
        )
        currentLoop = id
        loopStop = stop
        loopTask = Task {
            let end = await loop.run()
            self.loopEnded(id, end)
        }
    }

    /// Stops the poll loop, waits for its request in flight, then clears the highlights. Callers that overlap
    /// all wait for the loop; the first one to resume emits the single clear.
    private func retireLoop() async {
        guard let task = loopTask else { return }
        currentLoop = nil
        loopStop?.stop()
        await task.value
        guard loopTask == task else { return }
        loopTask = nil
        loopStop = nil
        continuation.yield(.keys(pressed: []))
    }

    private func loopEnded(_ id: Int, _ end: LiveEnd) {
        guard currentLoop == id else { return }
        currentLoop = nil
        loopTask = nil
        loopStop = nil
        lastEnd = end
        continuation.yield(.keys(pressed: []))
        becomeCached()
    }
}
