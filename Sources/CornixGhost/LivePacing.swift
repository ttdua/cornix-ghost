import Foundation

/// Minimum gap between matrix requests: USB is capped at 60 Hz, Bluetooth is paced by its own replies.
enum LivePacing {
    static func minInterval(_ kind: ConnectionKind) -> Duration {
        switch kind {
        case .usb: return .seconds(1) / 60
        case .bluetooth: return .zero
        }
    }
}

enum PressedDiff {
    static func changes(
        old: Set<MatrixPosition>,
        new: Set<MatrixPosition>
    ) -> (pressed: Set<MatrixPosition>, released: Set<MatrixPosition>) {
        (new.subtracting(old), old.subtracting(new))
    }
}

/// A clock reduced to what the live loops need: a monotonic reading and a sleep, so an
/// `any Clock<Duration>` can be used without opening its `Instant` type at every call site.
struct LiveClock: Sendable {
    let now: @Sendable () -> Duration
    let sleep: @Sendable (Duration) async throws -> Void
}

extension Clock where Duration == Swift.Duration {
    func erased() -> LiveClock {
        let origin = now
        return LiveClock(now: { origin.duration(to: self.now) }, sleep: { try await self.sleep(for: $0) })
    }
}
