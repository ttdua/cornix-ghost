import Foundation

enum ConnectionState: Equatable, Sendable {
    case notConnected, usb, bluetooth, pausedForEntropy, pausedManually
}

enum SessionUpdate: Equatable, Sendable {
    case state(ConnectionState)
    case layout(VialLayout)
    case live(LiveEvent)
    /// Whether a lock is owed (the keyboard may be unlocked); Unlock… is offered only when false.
    case lockPending(Bool)
}

/// Keeps the shown layout in step with the keyboard: identify, show the cache, read in the background, replace if changed.
/// `.state`, `.layout`, `.live` and `.lockPending` reach the main actor; all HID work and decoding run on the session's actor and detached tasks.
/// No timers: the session reacts to device events, Entropy changes and `reload()` only.
/// `start()`, `stop()` and `reload()` may be called from any thread, `start()` once.
final class KeyboardSession: @unchecked Sendable {
    private let devices: VialDeviceSource
    private let entropy: EntropyWatcher
    private let core: SessionCore
    private let lock = NSLock()
    private var events: AsyncStream<SessionEvent>.Continuation?

    init(devices: VialDeviceSource, cache: LayoutCache, entropy: EntropyWatcher,
         deliver: @escaping @MainActor (SessionUpdate) -> Void,
         beforeYield: @escaping @Sendable (VialDevice) async -> Void = { _ in },
         liveTiming: LiveTiming = LiveTiming()) {
        self.devices = devices
        self.entropy = entropy
        core = SessionCore(devices: devices, cache: cache, entropy: entropy, deliver: deliver, beforeYield: beforeYield, liveTiming: liveTiming)
    }

    func start() {
        let (stream, continuation) = AsyncStream<SessionEvent>.makeStream()
        lock.withLock { events = continuation }
        // Handlers first, so no change between reading `isRunning` in `.start` and now is lost.
        entropy.onChange = { continuation.yield(.entropy($0)) }
        continuation.yield(.start)
        Task.detached { [core] in
            for await event in stream { await core.handle(event) }
            await core.shutdown()
        }
        // Setting the handler replays `.attached` for boards already present (on the transport's queue).
        devices.onEvent = { continuation.yield(.device($0)) }
    }

    /// Forces a read; ignored unless a keyboard is connected and the session is not paused.
    func reload() { send(.reload) }

    /// Manual pause, same effect as the Entropy gate. Not persisted: a new run starts unpaused. Calls before `start()` are ignored.
    func setPaused(_ paused: Bool) { send(.pause(paused)) }

    /// Starts the unlock flow; ignored unless connected, locked and not paused.
    func beginUnlock() { send(.beginUnlock) }

    func cancelUnlock() { send(.cancelUnlock) }

    /// Hidden, sleeping or screen-locked: polling stops (no lock is sent) while any reason is set.
    func setSuspended(_ reason: SuspendReason, _ on: Bool) { send(.suspend(reason, on)) }

    /// Quit: locks the keyboard when live mode may have left it unlocked, then stops. Blocks the caller for at most
    /// `timeout`; `lockNow` delivers nothing to the main actor first, so a main-thread caller cannot deadlock.
    /// A live request in flight is abandoned, so `FE 08` is written after the transport's quarantine (at most 250 ms)
    /// even when that request hangs; this semaphore bounds the wait for its reply.
    func stopAndLock(timeout: Duration) {
        let done = DispatchSemaphore(value: 0)
        Task.detached { [core] in
            await core.lockNow()
            done.signal()
        }
        let seconds = Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18
        if done.wait(timeout: .now() + seconds) == .timedOut { Log.debug("quit lock timed out") }
        stop()
    }

    func stop() {
        entropy.onChange = nil
        devices.onEvent = nil
        lock.withLock { () -> AsyncStream<SessionEvent>.Continuation? in
            defer { events = nil }
            return events
        }?.finish()
    }

    #if DEBUG
    /// Test-only: returns once every event sent so far was handled, without waiting for a running read.
    func flush() async {
        await withCheckedContinuation { continuation in
            if lock.withLock({ events })?.yield(.flush(continuation)) == nil { continuation.resume() }
        }
    }

    /// Test-only: returns once every event sent so far was handled and any running read finished.
    func settle() async {
        await withCheckedContinuation { continuation in
            if lock.withLock({ events })?.yield(.barrier(continuation)) == nil { continuation.resume() }
        }
    }
    #endif

    private func send(_ event: SessionEvent) {
        lock.withLock { events }?.yield(event)
    }
}
