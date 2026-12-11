import Foundation

/// The Vial unlock handshake: `FE 05` for the keys to hold, `FE 06` to start, then `FE 07` polls back-to-back
/// (at least `minInterval` apart) until unlocked, declined by the keyboard, stopped by the session or failed.
/// Stopping never sends `FE 08`. Only quitting mid-flow (`LiveKeys.lockAbandoningRequest`) cancels a request in flight and ends the countdown with `FE 08`.
struct UnlockFlow: Sendable {
    enum End: Equatable, Sendable {
        case unlocked
        /// The keyboard stopped the countdown while still locked.
        case declined
        case cancelled
        case failed
    }

    static let minInterval: Duration = .milliseconds(100)

    let client: VialClient
    let clock: LiveClock
    let stop: StopSignal
    let emit: @Sendable (LiveEvent) -> Void

    func run() async -> End {
        do {
            let status = try await client.unlockStatus()
            if status.unlocked { return .unlocked }
            if stop.isStopped { return .cancelled }
            try await client.startUnlock()
            emit(.unlocking(keys: status.keys, remaining: nil))
            var last: Int?
            while true {
                if stop.isStopped { return .cancelled }
                let start = clock.now()
                let poll = try await client.pollUnlock()
                if poll.unlocked { return .unlocked }
                if stop.isStopped { return .cancelled }
                if !poll.inProgress { return .declined }
                if poll.remaining != last {
                    last = poll.remaining
                    emit(.unlocking(keys: status.keys, remaining: poll.remaining))
                }
                let wait = Self.minInterval - (clock.now() - start)
                if wait > .zero { await stop.sleep(on: clock, for: wait) }
            }
        } catch {
            Log.debug("unlock failed: \(error)")
            return .failed
        }
    }
}
