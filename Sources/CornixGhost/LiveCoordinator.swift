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
/// reports connection changes and yields; events go to `forward` in order.
actor LiveCoordinator {
    private enum Mode { case cached, unlocking, live }

    private let forward: @Sendable (LiveEvent) async -> Void
    private let timing: LiveTiming

    private var keys: LiveKeys?
    private var client: VialClient?
    private var consumer: Task<Void, Never>?
    private var token = 0
    private var mode = Mode.cached
    /// Set on unlock success or silent live entry; cleared only by a status that says locked or a successful `FE 08`.
    private(set) var mayBeUnlocked = false
    private var reasons: Set<SuspendReason> = []
    private var recoveries = 0
    /// Once a lock was requested the keyboard is going away: no recovery, and (for quit) no more forwarding.
    private var locking = false
    private var muted = false

    init(timing: LiveTiming = LiveTiming(), forward: @escaping @Sendable (LiveEvent) async -> Void) {
        self.timing = timing
        self.forward = forward
    }

    // MARK: Connection

    /// Starts live handling for the connected keyboard (replacing an earlier `LiveKeys`, e.g. after a matrix
    /// size change) and goes live without a prompt when the keyboard is already unlocked.
    func connected(client: VialClient, rows: Int, cols: Int, transport: ConnectionKind) async {
        token += 1
        let id = token
        await teardown()
        guard token == id else { return }
        let keys = LiveKeys(client: client, rows: rows, cols: cols, transport: transport, statusInterval: timing.statusInterval)
        self.keys = keys
        self.client = client
        mode = .cached
        recoveries = 0
        locking = false
        consumer = Task { [forward] in
            for await event in keys.events {
                if await self.observe(event, id: id, keys: keys) { await forward(event) }
            }
        }
        if !reasons.isEmpty { await keys.suspend() }
        await keys.enterIfUnlocked()
    }

    /// The device is gone or closed without a lock (unplug, switch, shutdown): stop and forget.
    func disconnected() async {
        token += 1
        await teardown()
        mayBeUnlocked = false
        mode = .cached
    }

    // MARK: Commands

    /// Only while connected, known locked (no lock owed) and idle.
    func beginUnlock() async {
        guard let keys, mode == .cached, !mayBeUnlocked, !locking else { return }
        // Mark it now: a quit right after this must still lock, before the first `.unlocking` event is seen.
        mode = .unlocking
        await keys.beginUnlock()
    }

    func cancelUnlock() async {
        await keys?.cancelUnlock()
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
        _ = await lockIfOwed()
    }

    /// Quit path. Same lock, but nothing more is forwarded: the caller may be the main thread, blocked on this.
    @discardableResult
    func lockNow() async -> Bool {
        muted = true
        return await lockIfOwed()
    }

    private func lockIfOwed() async -> Bool {
        guard let keys, mayBeUnlocked || mode == .unlocking else { return true }
        locking = true
        let locked = await keys.lock()
        if locked { mayBeUnlocked = false } else { Log.debug("lock failed, keyboard may stay unlocked") }
        return locked
    }

    // MARK: Event handling

    /// Updates the state from one event, in stream order. Returns whether the event is to be forwarded.
    private func observe(_ event: LiveEvent, id: Int, keys: LiveKeys) async -> Bool {
        let forwarded = !muted
        guard id == token else { return forwarded }
        switch event {
        case .unlocking:
            mode = .unlocking
        case .live:
            mode = .live
            mayBeUnlocked = true
            recoveries = 0
        case .keys:
            break
        case .cached:
            mode = .cached
            let end = await keys.lastEnd
            guard id == token else { return forwarded }
            switch end {
            case nil, .locked?: mayBeUnlocked = false
            case .failed?: startRecovery(id: id, keys: keys)
            case .stopped?: break
            }
        }
        return forwarded
    }

    // MARK: Recovery after a failed poll

    /// Re-reads `FE 05` a few times. Unlocked → live again; locked → stays cached and no lock is owed;
    /// unknown → stays cached with the lock still owed (quit still sends `FE 08`).
    private func startRecovery(id: Int, keys: LiveKeys) {
        guard !locking, recoveries < timing.maxRecoveries, let client else { return }
        recoveries += 1
        Task { await self.recover(id: id, keys: keys, client: client) }
    }

    private func recover(id: Int, keys: LiveKeys, client: VialClient) async {
        for _ in 0..<timing.retries {
            try? await Task.sleep(for: timing.retryDelay)
            guard id == token, !locking else { return }
            guard let status = try? await client.unlockStatus() else { continue }
            guard id == token, !locking else { return }
            if status.unlocked {
                await keys.enterIfUnlocked()
            } else {
                mayBeUnlocked = false
            }
            return
        }
    }

    // MARK: Teardown

    /// Ends the current `LiveKeys` without locking and lets its consumer drain, so queued events are
    /// forwarded in order; reports `.cached` when live mode was showing.
    private func teardown() async {
        guard let keys else { return }
        let drained = consumer
        let wasShowing = mode != .cached
        self.keys = nil
        client = nil
        consumer = nil
        await keys.stop()
        await drained?.value
        if wasShowing, !muted { await forward(.cached) }
    }
}
