import Foundation

enum SuspendReason: Hashable, Sendable {
    case hidden, sleeping, screenLocked
}

/// Timing knobs of live mode; tests shrink them.
struct LiveTiming: Sendable {
    /// How often a running poll re-reads `FE 05` to notice a re-lock.
    var statusInterval: Duration = .seconds(1)
    /// Per-request timeout of the live client.
    var requestTimeout: Duration = .milliseconds(500)
    /// Wait before each `FE 05` re-read after a failed poll, and how many re-reads one recovery makes.
    var retryDelay: Duration = .milliseconds(500)
    var retries = 3
    /// Recoveries allowed without a successful return to live in between.
    var maxRecoveries = 3
}

/// Owns the live lifecycle for the session: the `LiveKeys` of the connected keyboard, whether the keyboard
/// may still be unlocked (so a lock is owed), and the reasons polling is suspended. `SessionCore` only
/// reports connection changes and yields.
///
/// Two stages keep the state independent of delivery: a consumer per `LiveKeys` observes every event at once
/// (never waiting on the main actor) and queues it on one ordered stream; a single forwarder delivers that
/// stream to `forward`. A slow or blocked delivery therefore never hides a state change from `quitNow`.
actor LiveCoordinator {
    private enum Mode { case cached, unlocking, live }

    private let forward: @Sendable (LiveEvent) async -> Void
    private let forwardLockPending: @Sendable (Bool) async -> Void
    private let timing: LiveTiming

    private var keys: LiveKeys?
    private var client: VialClient?
    private var consumer: Task<Void, Never>?
    /// What the forwarder delivers: live events and changes of `mayBeUnlocked`, in the order they happened.
    private enum Delivery: Sendable { case event(LiveEvent), lockPending(Bool) }
    private let queue: AsyncStream<Delivery>.Continuation
    private let mutedFlag = MutedFlag()
    private var forwarder: Task<Void, Never>?
    /// What the main actor will show once the queue is delivered: true after `.unlocking`/`.live`, false after `.cached`.
    /// Only one consumer runs at a time (teardowns are serialized), so the queue order matches this flag.
    private var queuedShowing = false
    /// The teardown that runs last; each new teardown waits for it, so drains and their `.cached` never interleave.
    private var teardownTask: Task<Void, Never>?
    private var token = 0
    /// Token of the connection whose `enterIfUnlocked` is in flight: the board may be about to go live, so a lock is owed.
    private var entering: Int?
    private var isShutDown = false
    private var mode = Mode.cached
    /// Events observed on the current connection; `connected` compares it to see whether the flow already reported.
    private var observed = 0
    /// Set on unlock success or silent live entry; cleared only by a status that says locked or a successful `FE 08`.
    private(set) var mayBeUnlocked = false {
        didSet { if mayBeUnlocked != oldValue { queue.yield(.lockPending(mayBeUnlocked)) } }
    }
    private var reasons: Set<SuspendReason> = []
    private var recoveries = 0
    private var recoveryTask: Task<Void, Never>?
    /// Once a lock was requested the keyboard is going away: no recovery, and (for quit) no more forwarding.
    private var locking = false
    private var muted: Bool {
        get { mutedFlag.value }
        set { mutedFlag.value = newValue }
    }
    private let delivery: AsyncStream<Delivery>

    /// `lockPending` receives every change of `mayBeUnlocked`, in order with the events, so the menu can offer
    /// Unlock… only when the keyboard is known locked.
    init(timing: LiveTiming = LiveTiming(), forward: @escaping @Sendable (LiveEvent) async -> Void,
         lockPending: @escaping @Sendable (Bool) async -> Void = { _ in }) {
        self.timing = timing
        self.forward = forward
        forwardLockPending = lockPending
        (delivery, queue) = AsyncStream.makeStream()
    }

    /// Thread-safe flag: the forwarder reads it without hopping onto the actor.
    private final class MutedFlag: @unchecked Sendable {
        private let lock = NSLock()
        private var flag = false
        var value: Bool {
            get { lock.withLock { flag } }
            set { lock.withLock { flag = newValue } }
        }
    }

    // MARK: Connection

    /// Starts live handling for the connected keyboard (replacing an earlier `LiveKeys`, e.g. after a matrix
    /// size change) and goes live when the keyboard is already unlocked or starts the unlock flow when it is locked.
    func connected(client: VialClient, rows: Int, cols: Int, transport: ConnectionKind) async {
        // Quitting or shut down: no new live entry.
        guard !muted, !isShutDown else { return }
        startForwarder()
        token += 1
        let id = token
        await teardown()
        guard token == id, !muted, !isShutDown else { return }
        let keys = LiveKeys(client: client, rows: rows, cols: cols, transport: transport, statusInterval: timing.statusInterval)
        self.keys = keys
        self.client = client
        mode = .cached
        observed = 0
        recoveries = 0
        locking = false
        consumer = Task { [queue] in
            for await event in keys.events {
                await self.observe(event, id: id, keys: keys)
                queue.yield(.event(event))
            }
        }
        // Owed from here: a yield or quit during the entry status read must lock (its `lock()` makes the entry stale).
        entering = id
        if !reasons.isEmpty { await keys.suspend() }
        let seen = observed
        let result = await keys.enterIfUnlocked()
        if entering == id { entering = nil }
        guard token == id else { return }
        // Set from the result, not from the events: a quit may run before they are observed.
        switch result {
        // A lock that already completed (quit) must not owe a second one.
        case .live: if !locking { mayBeUnlocked = true }
        // No event observed since the call means the flow is still running; otherwise `observe` already knows its state.
        case .unlocking: if observed == seen, mode == .cached { mode = .unlocking }
        case .cached: break
        }
    }

    private func startForwarder() {
        guard forwarder == nil else { return }
        let muted = mutedFlag
        let events = delivery
        forwarder = Task { [forward, forwardLockPending] in
            for await item in events where !muted.value {
                switch item {
                case .event(let event): await forward(event)
                case .lockPending(let pending): await forwardLockPending(pending)
                }
            }
        }
    }

    /// The device is gone or closed without a lock (unplug, switch, shutdown): stop and forget.
    func disconnected() async {
        token += 1
        await teardown()
        mayBeUnlocked = false
        mode = .cached
    }

    /// Session end: like `disconnected()`, then the forwarder delivers what is queued and ends.
    func shutdown() async {
        isShutDown = true
        await disconnected()
        queue.finish()
    }

    // MARK: Commands

    /// Only while connected, known locked (no lock owed) and idle.
    func beginUnlock() async {
        guard let keys, mode == .cached, !mayBeUnlocked, !locking else { return }
        // Mark it now: a quit right after this must still lock, before the first `.unlocking` event is seen.
        mode = .unlocking
        let started = await keys.beginUnlock()
        // `LiveKeys` ignored it (not cached): do not stay in `.unlocking`.
        if !started, mode == .unlocking { mode = .cached }
    }

    func setSuspended(_ reason: SuspendReason, _ on: Bool) async {
        let wasEmpty = reasons.isEmpty
        if on { reasons.insert(reason) } else { reasons.remove(reason) }
        guard let keys else { return }
        if wasEmpty, !reasons.isEmpty {
            await keys.suspend()
        } else if !wasEmpty, reasons.isEmpty {
            await keys.resume()
        }
    }

    /// Before a pause closes the device: locks when a lock is owed; a failure is logged only.
    func lockForYield() async {
        _ = await lockIfOwed { await $0.lock() }
    }

    /// Quit path. Nothing more is forwarded (the caller may be the main thread, blocked on this). By default a live
    /// keyboard stays unlocked, so the next launch goes live without a hold; with `lockKeyboard` a lock that is owed
    /// is sent. A flow still counting down is always ended with `FE 08`. A request in flight is abandoned so the write
    /// happens within the quit bound; otherwise the session just stops.
    @discardableResult
    func quitNow(lockKeyboard: Bool = false) async -> Bool {
        muted = true
        // A recovery status read in flight is abandoned too; the cancelled recovery then stops at its `locking` check.
        recoveryTask?.cancel()
        guard lockKeyboard || mode == .unlocking else {
            // Also stops an entry status read in flight, so it cannot start a flow after the quit.
            await keys?.stop()
            return true
        }
        return await lockIfOwed { await $0.lockAbandoningRequest() }
    }

    /// Sends `FE 08` through `send` when owed. `LiveKeys.lock` first awaits any request in flight (up to
    /// `requestTimeout`) before it sends; only the quit path abandons that request instead.
    private func lockIfOwed(_ send: (LiveKeys) async -> Bool) async -> Bool {
        guard let keys, mayBeUnlocked || mode == .unlocking || entering == token else { return true }
        locking = true
        let locked = await send(keys)
        if locked { mayBeUnlocked = false } else { Log.debug("lock failed, keyboard may stay unlocked") }
        return locked
    }

    // MARK: Event handling

    /// Updates the state from one event, in stream order. Never waits for delivery.
    private func observe(_ event: LiveEvent, id: Int, keys: LiveKeys) async {
        switch event {
        case .unlocking, .live: queuedShowing = true
        case .cached: queuedShowing = false
        case .keys: break
        }
        guard id == token else { return }
        observed += 1
        switch event {
        case .unlocking:
            mode = .unlocking
        case .live:
            // A `.live` queued before a successful lock must not make the lock owed again.
            guard !locking else { return }
            mode = .live
            mayBeUnlocked = true
            recoveries = 0
        case .keys:
            break
        case .cached:
            mode = .cached
            let end = await keys.lastEnd
            guard id == token else { return }
            switch end {
            case nil, .locked?: mayBeUnlocked = false
            // Retry only when a lock may be pending; a failed status read at connect owes nothing.
            case .failed?: if mayBeUnlocked { startRecovery(id: id, keys: keys) }
            case .stopped?: break
            }
        }
    }

    // MARK: Recovery after a failed poll

    /// Re-reads `FE 05` a few times. Unlocked → live again; locked → stays cached and no lock is owed;
    /// unknown → stays cached with the lock still owed (quit still sends `FE 08`).
    private func startRecovery(id: Int, keys: LiveKeys) {
        guard !locking, recoveries < timing.maxRecoveries, let client else { return }
        recoveries += 1
        recoveryTask = Task { await self.recover(id: id, keys: keys, client: client) }
    }

    private func recover(id: Int, keys: LiveKeys, client: VialClient) async {
        for _ in 0..<timing.retries {
            try? await Task.sleep(for: timing.retryDelay)
            guard id == token, !locking else { return }
            guard let status = try? await client.unlockStatus() else { continue }
            guard id == token, !locking else { return }
            if status.unlocked {
                entering = id
                let entered = await keys.recoverIfUnlocked()
                if entering == id { entering = nil }
                if entered, id == token { mayBeUnlocked = true }
            } else {
                mayBeUnlocked = false
            }
            return
        }
    }

    // MARK: Teardown

    /// Ends the current `LiveKeys` without locking and lets its consumer drain, so every event is queued in order;
    /// then queues `.cached` when the last queued event leaves live mode showing. Waits for observation only, never delivery.
    /// Chained after the previous teardown, so a caller that finds nothing to stop still waits for an earlier drain
    /// (e.g. a size change still stopping the old `LiveKeys`) before a new consumer can start.
    private func teardown() async {
        let previous = teardownTask
        let keys = self.keys
        let drained = consumer
        self.keys = nil
        client = nil
        consumer = nil
        let task = Task {
            await previous?.value
            guard let keys else { return }
            await keys.stop()
            await drained?.value
            self.queueCachedIfShowing()
        }
        teardownTask = task
        await task.value
    }

    private func queueCachedIfShowing() {
        guard queuedShowing else { return }
        queuedShowing = false
        queue.yield(.event(.cached))
    }
}
