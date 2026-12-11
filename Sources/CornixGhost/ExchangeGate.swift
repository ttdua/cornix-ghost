import Foundation

/// Serial request/reply gate shared by the IOKit transport and the test fake.
///
/// One request is in flight at a time; later callers wait in FIFO order. A report is accepted only
/// while a request is in flight (so after its send started) and only if `accepts` says it answers
/// that request; anything else, such as a late reply to a timed-out request, is dropped.
/// Vial `FE xx` replies carry no echo, so after a request times out or is cancelled in flight the gate
/// quarantines: it drops every report for `min(timeout, 250 ms)` and sends the next request only after that.
/// State lives on `queue`: `send` and `accepts` run there, and `deliver`/`failAll` must be called there.
final class ExchangeGate: @unchecked Sendable {
    private struct Request {
        let id: UInt64
        let timeout: Duration
        let send: () throws -> Void
        let accepts: ([UInt8]) -> Bool
        let continuation: CheckedContinuation<[UInt8], Error>
    }

    private let queue: DispatchQueue
    private var waiting: [Request] = []
    private var current: Request?
    private var timer: DispatchSourceTimer?
    private var quarantine: DispatchSourceTimer?
    private static let defaultMaxQuarantine = Duration.milliseconds(250)
    private let maxQuarantine: Duration
    private var nextID: UInt64 = 0
    /// Requests whose ID is issued but which have not reached `waiting` yet, and those of them already cancelled.
    private var announced: Set<UInt64> = []
    private var cancelledEarly: Set<UInt64> = []

    /// `maxQuarantine` is injectable so tests can use a margin that survives slow CI runners.
    init(queue: DispatchQueue, maxQuarantine: Duration = ExchangeGate.defaultMaxQuarantine) {
        self.queue = queue
        self.maxQuarantine = maxQuarantine
    }

    func run(
        timeout: Duration,
        send: @escaping () throws -> Void,
        accepts: @escaping ([UInt8]) -> Bool = { _ in true }
    ) async throws -> [UInt8] {
        dispatchPrecondition(condition: .notOnQueue(queue))
        let id = queue.sync { () -> UInt64 in
            nextID += 1
            announced.insert(nextID)
            return nextID
        }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                queue.async { [self] in
                    announced.remove(id)
                    if cancelledEarly.remove(id) != nil {
                        continuation.resume(throwing: CancellationError())
                        return
                    }
                    waiting.append(Request(id: id, timeout: timeout, send: send, accepts: accepts, continuation: continuation))
                    startNextIfIdle()
                }
            }
        } onCancel: {
            queue.async { [self] in cancel(id: id) }
        }
    }

    /// Hands an input report to the request in flight; dropped if none is in flight or it does not match.
    func deliver(_ report: [UInt8]) {
        dispatchPrecondition(condition: .onQueue(queue))
        guard quarantine == nil, let request = current, request.accepts(report) else { return }
        finishCurrent(.success(report))
    }

    /// Fails the request in flight and every waiting one, e.g. when the device is unplugged.
    func failAll(_ error: Error) {
        dispatchPrecondition(condition: .onQueue(queue))
        let queued = waiting
        waiting.removeAll()
        if current != nil { finishCurrent(.failure(error), startNext: false) }
        queued.forEach { $0.continuation.resume(throwing: error) }
    }

    private func startNextIfIdle() {
        while current == nil, quarantine == nil, !waiting.isEmpty {
            let request = waiting.removeFirst()
            current = request
            do {
                try request.send()
            } catch {
                finishCurrent(.failure(error), startNext: false)
                continue
            }
            // `send` may already have delivered the reply synchronously.
            if current?.id == request.id { armTimer(for: request) }
        }
    }

    private func armTimer(for request: Request) {
        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(deadline: .now() + Self.interval(request.timeout))
        source.setEventHandler { [weak self] in
            guard let self, self.current?.id == request.id else { return }
            self.finishAbandoned(request, error: VialTransportError.timeout)
        }
        timer = source
        source.resume()
    }

    /// Fails the in-flight request whose reply may still arrive, and drops reports until the quarantine ends.
    private func finishAbandoned(_ request: Request, error: Error) {
        finishCurrent(.failure(error), startNext: false)
        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(deadline: .now() + Self.interval(min(request.timeout, maxQuarantine)))
        source.setEventHandler { [weak self] in
            guard let self else { return }
            self.quarantine?.cancel()
            self.quarantine = nil
            self.startNextIfIdle()
        }
        quarantine = source
        source.resume()
    }

    private func finishCurrent(_ result: Result<[UInt8], Error>, startNext: Bool = true) {
        guard let request = current else { return }
        current = nil
        timer?.cancel()
        timer = nil
        request.continuation.resume(with: result)
        if startNext { startNextIfIdle() }
    }

    private func cancel(id: UInt64) {
        if let request = current, request.id == id {
            finishAbandoned(request, error: CancellationError())
        } else if let index = waiting.firstIndex(where: { $0.id == id }) {
            waiting.remove(at: index).continuation.resume(throwing: CancellationError())
        } else if announced.contains(id) {
            cancelledEarly.insert(id)
        }
    }

    private static func interval(_ duration: Duration) -> DispatchTimeInterval {
        let (seconds, attoseconds) = duration.components
        let nanoseconds = max(0, seconds) * 1_000_000_000 + max(0, attoseconds) / 1_000_000_000
        return .nanoseconds(Int(clamping: nanoseconds))
    }
}
