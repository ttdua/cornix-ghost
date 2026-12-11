/// At most one pending sleep until the next `LT` hold threshold. Idle without a deadline.
@MainActor
final class LayerHoldTimer {
    typealias Instant = ContinuousClock.Instant

    private let now: () -> Instant
    private let sleep: (Duration) async throws -> Void
    private let fire: (Instant) -> Void
    private var task: Task<Void, Never>?
    private var pendingDeadline: Instant?

    init(now: @escaping () -> Instant,
         sleep: @escaping (Duration) async throws -> Void,
         fire: @escaping (Instant) -> Void) {
        self.now = now
        self.sleep = sleep
        self.fire = fire
    }

    var isPending: Bool { task != nil }

    /// Waits for `deadline`, replacing any pending wait; nil cancels. Calls `fire(deadline)` on wake.
    func schedule(deadline: Instant?) {
        guard deadline != pendingDeadline || task == nil else { return }
        task?.cancel()
        task = nil
        pendingDeadline = nil
        guard let deadline else { return }
        pendingDeadline = deadline
        let wait = deadline - now()
        let sleep = sleep
        task = Task { [weak self] in
            do { try await sleep(wait) } catch { return }
            guard !Task.isCancelled, let self else { return }
            self.task = nil
            self.pendingDeadline = nil
            self.fire(deadline)
        }
    }
}
