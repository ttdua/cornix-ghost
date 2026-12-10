import Foundation

enum LiveEvent: Equatable, Sendable {
    case unlocking(keys: [MatrixPosition], remaining: Int?)
    case live
    case cached
    case keys(pressed: Set<MatrixPosition>)
}

/// Unlock flow and live key polling for one connected keyboard. Events come out of `events` in order,
/// so `.keys` can never overtake `.cached`. All HID work runs off the main thread.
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

    /// Goes live without a prompt when the keyboard is already unlocked; otherwise (or on failure) stays cached.
    func enterIfUnlocked() async {
        guard mode == .cached else { return }
        do {
            let unlocked = try await client.unlockStatus().unlocked
            guard mode == .cached else { return }
            if unlocked { goLive() } else { continuation.yield(.cached) }
        } catch {
            Log.debug("live status failed: \(error)")
            lastEnd = .failed
            continuation.yield(.cached)
        }
    }

    /// Starts the unlock flow and returns at once; ignored unless cached.
    func beginUnlock() {
        guard mode == .cached else { return }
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

    func cancelUnlock() async {
        guard mode == .unlocking, let task = flowTask else { return }
        flowStop?.stop()
        await task.value
    }

    /// Stops polling and clears the highlights; the device stays unlocked.
    func suspend() async {
        guard mode == .live else { return }
        mode = .suspended
        await stopLoop()
        continuation.yield(.keys(pressed: []))
    }

    /// Re-reads `FE 05`: still unlocked → polling resumes with an empty baseline, else cached.
    func resume() async {
        guard mode == .suspended else { return }
        do {
            let unlocked = try await client.unlockStatus().unlocked
            guard mode == .suspended else { return }
            if unlocked {
                mode = .live
                startLoop()
            } else {
                lastEnd = .locked
                becomeCached()
            }
        } catch {
            Log.debug("live resume failed: \(error)")
            lastEnd = .failed
            becomeCached()
        }
    }

    /// Stops everything, waits for the request in flight, then sends `FE 08` (bounded by the client timeout).
    func lock() async {
        await cancelUnlock()
        let wasPolling = loopTask != nil
        await stopLoop()
        if wasPolling { continuation.yield(.keys(pressed: [])) }
        do {
            try await client.lock()
        } catch {
            Log.debug("lock failed: \(error)")
        }
        lastEnd = .stopped
        becomeCached()
    }

    /// Ends live mode without locking and finishes `events`.
    func stop() async {
        await cancelUnlock()
        let wasPolling = loopTask != nil
        await stopLoop()
        if wasPolling { continuation.yield(.keys(pressed: [])) }
        if mode != .cached {
            lastEnd = .stopped
            becomeCached()
        }
        continuation.finish()
    }

    // MARK: Internals

    private func goLive() {
        mode = .live
        lastEnd = nil
        continuation.yield(.live)
        startLoop()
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

    private func stopLoop() async {
        guard let task = loopTask else { return }
        loopTask = nil
        currentLoop = nil
        loopStop?.stop()
        loopStop = nil
        await task.value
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
