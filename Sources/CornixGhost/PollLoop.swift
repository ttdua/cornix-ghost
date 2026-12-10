import Foundation

/// How a live loop or unlock flow ended on its own, or `stopped` when asked to.
enum LiveEnd: Equatable, Sendable {
    case stopped
    case locked
    case failed
}

/// Asks a running task to stop without cancelling it: a cancelled exchange would make `ExchangeGate`
/// quarantine the device for 250 ms. Only the pause between requests is woken early.
final class StopSignal: @unchecked Sendable {
    private let lock = NSLock()
    private var stopped = false
    private var sleeper: Task<Void, Never>?

    var isStopped: Bool { lock.withLock { stopped } }

    func stop() {
        let task = lock.withLock { () -> Task<Void, Never>? in
            stopped = true
            return sleeper
        }
        task?.cancel()
    }

    /// Sleeps `duration`, returning early when stopped.
    func sleep(on clock: LiveClock, for duration: Duration) async {
        let task = lock.withLock { () -> Task<Void, Never>? in
            guard !stopped else { return nil }
            let task = Task<Void, Never> { try? await clock.sleep(duration) }
            sleeper = task
            return task
        }
        await task?.value
    }
}

/// Reads the matrix with one request in flight, publishing only changes. Sleeps only between requests,
/// to honour the minimum interval, and reads `FE 05` about every `statusInterval` to notice a re-lock.
struct PollLoop: Sendable {
    let client: VialClient
    let rows: Int
    let cols: Int
    let interval: Duration
    let statusInterval: Duration
    let clock: LiveClock
    let stop: StopSignal
    /// Called with the full pressed set whenever it changes.
    let publish: @Sendable (Set<MatrixPosition>) -> Void

    func run() async -> LiveEnd {
        var published = Set<MatrixPosition>()
        var nextStatus = clock.now() + statusInterval
        // The loop always follows a status read (entry, resume or unlock), so that read counts as the previous start.
        var lastStart: Duration? = clock.now()
        /// Sleeps until `interval` has passed since the previous request start; false once stopped.
        func pace() async -> Bool {
            if let last = lastStart {
                let wait = interval - (clock.now() - last)
                if wait > .zero { await stop.sleep(on: clock, for: wait) }
            }
            guard !stop.isStopped else { return false }
            lastStart = clock.now()
            return true
        }
        while await pace() {
            do {
                let pressed = try await client.matrixState(rows: rows, cols: cols)
                let changes = PressedDiff.changes(old: published, new: pressed)
                if !changes.pressed.isEmpty || !changes.released.isEmpty {
                    published = pressed
                    publish(pressed)
                }
                if clock.now() >= nextStatus {
                    // The status read counts against the same cap as the matrix reads.
                    guard await pace() else { return .stopped }
                    guard try await client.unlockStatus().unlocked else { return .locked }
                    nextStatus = clock.now() + statusInterval
                }
            } catch {
                Log.debug("live poll failed: \(error)")
                return .failed
            }
        }
        return .stopped
    }
}
