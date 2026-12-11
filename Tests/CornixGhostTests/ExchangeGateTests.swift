import Foundation
import Testing
@testable import CornixGhost

@Suite struct ExchangeGateTests {
    private let queue = DispatchQueue(label: "ExchangeGateTests")

    /// Records each send (by label) on the gate queue and lets the test wait for the next one.
    private final class SendLog: @unchecked Sendable {
        private var labels: [String] = []
        private let stream: AsyncStream<String>
        private let continuation: AsyncStream<String>.Continuation
        private var iterator: AsyncStream<String>.Iterator

        init() {
            (stream, continuation) = AsyncStream.makeStream(of: String.self)
            iterator = stream.makeAsyncIterator()
        }

        func record(_ label: String) {
            labels.append(label)
            continuation.yield(label)
        }

        func next() async -> String? { await iterator.next() }
        var count: Int { labels.count }
    }

    @Test func secondWaits() async throws {
        let gate = ExchangeGate(queue: queue)
        let log = SendLog()
        let first = Task { try await gate.run(timeout: .seconds(5), send: { log.record("a") }) }
        let second = Task { try await gate.run(timeout: .seconds(5), send: { log.record("b") }) }

        let sentFirst = try #require(await log.next())
        try await Task.sleep(for: .milliseconds(50))
        #expect(queue.sync { log.count } == 1, "second request must wait for the first reply")

        queue.async { gate.deliver([UInt8](sentFirst.utf8)) }
        let sentSecond = try #require(await log.next())
        #expect(sentSecond != sentFirst)
        queue.async { gate.deliver([UInt8](sentSecond.utf8)) }

        #expect(try await first.value == [UInt8]("a".utf8))
        #expect(try await second.value == [UInt8]("b".utf8))
    }

    @Test func timeoutThenNext() async throws {
        let gate = ExchangeGate(queue: queue)
        await #expect(throws: VialTransportError.timeout) {
            try await gate.run(timeout: .milliseconds(30), send: {})
        }
        let reply = try await gate.run(timeout: .seconds(5), send: { gate.deliver([0x42]) })
        #expect(reply == [0x42])
    }

    @Test func staleReplyDiscarded() async throws {
        let gate = ExchangeGate(queue: queue)
        let first = try VialProtocol.keymapReadCommand(offset: 0, length: 28)
        let second = try VialProtocol.keymapReadCommand(offset: 28, length: 28)
        let staleReply = Array(first.prefix(4)) + [UInt8](repeating: 0xAA, count: 28)
        let ownReply = Array(second.prefix(4)) + [UInt8](repeating: 0xBB, count: 28)
        let accepts = { (reply: [UInt8]) in VialReplyMatch.isReply(reply, to: second) }

        await #expect(throws: VialTransportError.timeout) {
            try await gate.run(timeout: .milliseconds(30), send: {})
        }
        // Late reply while nothing is in flight: dropped.
        queue.sync { gate.deliver(staleReply) }
        // Another late copy arriving after the new send: does not match the new request, dropped.
        let reply = try await gate.run(timeout: .seconds(5), send: {
            gate.deliver(staleReply)
            gate.deliver(ownReply)
        }, accepts: accepts)
        #expect(reply == ownReply)
    }

    @Test @MainActor func runsOffMain() async throws {
        let gate = ExchangeGate(queue: queue)
        var sendOnMain = true
        var acceptsOnMain = true
        let reply = try await gate.run(timeout: .seconds(5), send: {
            sendOnMain = Thread.isMainThread
            gate.deliver([1])
        }, accepts: { _ in
            acceptsOnMain = Thread.isMainThread
            return true
        })
        #expect(reply == [1])
        #expect(!sendOnMain)
        #expect(!acceptsOnMain)

        await #expect(throws: VialTransportError.timeout) {
            try await gate.run(timeout: .milliseconds(20), send: { sendOnMain = Thread.isMainThread })
        }
        #expect(!sendOnMain)
    }

    @Test func failAllFailsPendingAndQueued() async throws {
        let gate = ExchangeGate(queue: queue)
        let log = SendLog()
        let first = Task { try await gate.run(timeout: .seconds(5), send: { log.record("a") }) }
        _ = await log.next()
        let second = Task { try await gate.run(timeout: .seconds(5), send: { log.record("b") }) }
        try await Task.sleep(for: .milliseconds(20))
        queue.async { gate.failAll(VialTransportError.unplugged) }
        await #expect(throws: VialTransportError.unplugged) { try await first.value }
        await #expect(throws: VialTransportError.unplugged) { try await second.value }
    }

    @Test func lateVialReplyQuarantined() async throws {
        // A 2 s quarantine leaves a wide margin for slow CI runners; the in-flight request is abandoned by
        // cancelling it, which starts the quarantine immediately (no timeout wait).
        let gate = ExchangeGate(queue: queue, maxQuarantine: .seconds(2))
        let block = VialProtocol.definitionBlockCommand(3)
        let keyboardID = VialProtocol.keyboardIDCommand()
        let lateBlock = [UInt8](repeating: 0xAA, count: 32)
        let idReply = [UInt8](repeating: 0xBB, count: 32)
        let log = SendLog()

        let abandoned = Task {
            try await gate.run(timeout: .seconds(5), send: { log.record("block") },
                               accepts: { VialReplyMatch.isReply($0, to: block) })
        }
        _ = await log.next()
        abandoned.cancel()
        await #expect(throws: CancellationError.self) { try await abandoned.value }
        let next = Task {
            try await gate.run(timeout: .seconds(5), send: { log.record("id") },
                               accepts: { VialReplyMatch.isReply($0, to: keyboardID) })
        }
        // The block reply arrives late, inside the quarantine; FE 00 must not be sent yet nor take it.
        try await Task.sleep(for: .milliseconds(10))
        queue.sync { gate.deliver(lateBlock) }
        #expect(queue.sync { log.count } == 1, "next request waits for the quarantine")

        _ = await log.next()
        queue.async { gate.deliver(idReply) }
        #expect(try await next.value == idReply)
    }

    @Test func cancelBeforeEnqueue() async throws {
        let gate = ExchangeGate(queue: queue)
        let log = SendLog()
        // Block the queue so the request cannot reach it before cancellation.
        let release = DispatchSemaphore(value: 0)
        queue.async { release.wait() }
        let task = Task { try await gate.run(timeout: .seconds(5), send: { log.record("x") }) }
        try await Task.sleep(for: .milliseconds(20))
        task.cancel()
        try await Task.sleep(for: .milliseconds(20))
        release.signal()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(queue.sync { log.count } == 0, "a cancelled request is never sent")
    }

    @Test func cancelWhileQueued() async throws {
        let gate = ExchangeGate(queue: queue)
        let log = SendLog()
        let first = Task { try await gate.run(timeout: .seconds(5), send: { log.record("a") }) }
        _ = await log.next()
        let second = Task { try await gate.run(timeout: .seconds(5), send: { log.record("b") }) }
        try await Task.sleep(for: .milliseconds(20))
        second.cancel()
        await #expect(throws: CancellationError.self) { try await second.value }
        queue.async { gate.deliver([1]) }
        #expect(try await first.value == [1])
        #expect(queue.sync { log.count } == 1, "the cancelled request is never sent")
    }

    @Test func cancelInFlightThenNextSent() async throws {
        let gate = ExchangeGate(queue: queue)
        let log = SendLog()
        let first = Task { try await gate.run(timeout: .seconds(5), send: { log.record("a") }) }
        _ = await log.next()
        let second = Task { try await gate.run(timeout: .seconds(5), send: { log.record("b") }) }
        try await Task.sleep(for: .milliseconds(20))
        first.cancel()
        await #expect(throws: CancellationError.self) { try await first.value }
        #expect(await log.next() == "b")
        queue.async { gate.deliver([2]) }
        #expect(try await second.value == [2])
    }

    @Test func sendFailureFailsOnlyThatRequest() async throws {
        let gate = ExchangeGate(queue: queue)
        await #expect(throws: VialTransportError.writeFailed(-1)) {
            try await gate.run(timeout: .seconds(5), send: { throw VialTransportError.writeFailed(-1) })
        }
        #expect(try await gate.run(timeout: .seconds(5), send: { gate.deliver([7]) }) == [7])
    }
}

@Suite struct VialReplyMatchTests {
    private func padded(_ bytes: [UInt8]) -> [UInt8] { bytes + [UInt8](repeating: 0, count: 32 - bytes.count) }

    @Test func matrixRequestAcceptsOnlyItsEcho() {
        let request = VialProtocol.matrixCommand()
        #expect(VialReplyMatch.isReply(padded([0x02, 0x03, 0x00, 0x06]), to: request))
        #expect(!VialReplyMatch.isReply(padded([0x11, 0x0A]), to: request))
        #expect(!VialReplyMatch.isReply(padded([0x02, 0x04]), to: request))
        #expect(!VialReplyMatch.isReply([0x02], to: request))
    }

    @Test func vialRepliesStillAcceptAnyReport() {
        #expect(VialReplyMatch.isReply(padded([0x01, 0x00, 0x03]), to: VialProtocol.unlockPollCommand()))
    }
}
