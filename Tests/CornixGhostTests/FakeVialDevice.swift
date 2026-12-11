import Foundation
@testable import CornixGhost

/// A Vial keyboard served from the fixtures through the same `ExchangeGate` as the real transport.
/// Records every sent report; request numbers are 0-based.
final class FakeVialDevice: VialDevice, @unchecked Sendable {
    enum Fault {
        /// Never answer request `n`, so it times out.
        case silent(at: Int)
        /// Unplug while request `n` is pending.
        case unplug(at: Int)
        /// Hold the reply to request `n` until `release()`; `waitUntilBlocked()` returns once it is held.
        case block(at: Int)
    }

    /// Scripted unlock and matrix behaviour. Queued replies are consumed in order; the last one repeats.
    struct LiveScript {
        /// Reply to `FE 05`, e.g. `[0, 0, 1, 1, 1, 2, 0xFF...]`.
        var status: [UInt8]
        /// Replies to `FE 07`, e.g. `[0, 1, 6]`.
        var polls: [[UInt8]] = []
        /// Replies to `02 03`, including the `02 03` echo.
        var matrices: [[UInt8]] = []
        /// Held back before every scripted reply (`FE 05`-`FE 08`, `02 03`).
        var replyDelay: Duration = .zero
    }

    static let fixtureIDReply: [UInt8] = [0x06, 0, 0, 0, 0xb9, 0xbc, 0x09, 0xb2, 0x9d, 0x37, 0x4c, 0xea]

    private let queue = DispatchQueue(label: "FakeVialDevice")
    private let gate: ExchangeGate
    private let definition: [UInt8]
    private let keymap: [UInt8]
    private let layers: Int
    private let fault: Fault?
    private var sentReports: [[UInt8]] = []
    private var sentTimes: [ContinuousClock.Instant] = []
    private var held: [UInt8]?
    private var live: LiveScript?
    private var silenced: Set<[UInt8]> = []
    private var blockedWaiters: [CheckedContinuation<Void, Never>] = []

    init(definitionXZ: Data, keymap: Data, layers: Int, fault: Fault? = nil) {
        gate = ExchangeGate(queue: queue)
        definition = [UInt8](definitionXZ)
        self.keymap = [UInt8](keymap)
        self.layers = layers
        self.fault = fault
    }

    /// Replaces the scripted unlock/matrix behaviour; without one, `FE 05`-`FE 08` and `02 03` get the old `FF` reply.
    func setLive(_ script: LiveScript?) { queue.sync { live = script } }

    /// From now on, requests starting with one of these two-byte prefixes (e.g. `[0xFE, 0x05]`) get no reply and time out.
    func setSilent(_ prefixes: [[UInt8]]) { queue.sync { silenced = Set(prefixes) } }

    /// The Cornix fixture: compressed definition, 10-layer keymap.
    static func cornix(fault: Fault? = nil) throws -> FakeVialDevice {
        let xz = try Data(contentsOf: Fixtures.directory.appendingPathComponent("cornix-vial-definition.xz"))
        return FakeVialDevice(definitionXZ: xz, keymap: try Fixtures.keymap(), layers: 10, fault: fault)
    }

    var sent: [[UInt8]] { queue.sync { sentReports } }

    /// When each report in `sent` was written, in the same order.
    var sentAt: [ContinuousClock.Instant] { queue.sync { sentTimes } }

    /// When `command` was first written, if ever.
    func firstSendTime(of command: [UInt8]) -> ContinuousClock.Instant? {
        queue.sync { sentReports.firstIndex(of: command).map { sentTimes[$0] } }
    }

    func exchange(_ report: [UInt8], timeout: Duration) async throws -> [UInt8] {
        try await gate.run(timeout: timeout, send: { [self] in
            let index = sentReports.count
            sentReports.append(report)
            sentTimes.append(.now)
            switch fault {
            case .silent(at: index)?:
                return
            case .unplug(at: index)?:
                queue.async { self.gate.failAll(VialTransportError.unplugged) }
            case .block(at: index)?:
                held = self.reply(to: report)
                let waiters = blockedWaiters
                blockedWaiters = []
                waiters.forEach { $0.resume() }
            default:
                if silenced.contains([report[0], report[1]]) { return }
                let reply = self.reply(to: report)
                let delay = isLive(report) ? live?.replyDelay ?? .zero : .zero
                if delay > .zero {
                    queue.asyncAfter(deadline: .now() + .nanoseconds(Int(delay.components.seconds * 1_000_000_000 + delay.components.attoseconds / 1_000_000_000))) {
                        self.gate.deliver(reply)
                    }
                } else {
                    queue.async { self.gate.deliver(reply) }
                }
            }
        }, accepts: { VialReplyMatch.isReply($0, to: report) })
    }

    /// Suspends until the `.block` request has been sent.
    func waitUntilBlocked() async {
        await withCheckedContinuation { continuation in
            queue.async {
                if self.held != nil { continuation.resume() } else { self.blockedWaiters.append(continuation) }
            }
        }
    }

    /// Delivers the held reply; later requests are answered normally.
    func release() {
        queue.async {
            guard let reply = self.held else { return }
            self.held = nil
            self.gate.deliver(reply)
        }
    }

    private func isLive(_ report: [UInt8]) -> Bool {
        (report[0] == 0xFE && (0x05...0x08).contains(report[1])) || (report[0] == 0x02 && report[1] == 0x03)
    }

    /// Next scripted reply: pops the head while more remain, else repeats the last one.
    private func next(_ replies: inout [[UInt8]]) -> [UInt8] {
        replies.count > 1 ? replies.removeFirst() : (replies.first ?? [])
    }

    private func reply(to report: [UInt8]) -> [UInt8] {
        let body: [UInt8]
        switch (report[0], report[1]) {
        case (0xFE, 0x05) where live != nil:
            body = live!.status
        case (0xFE, 0x06) where live != nil, (0xFE, 0x08) where live != nil:
            body = [0x00]
        case (0xFE, 0x07) where live != nil:
            body = next(&live!.polls)
        case (0x02, 0x03) where live != nil:
            body = next(&live!.matrices)
        case (0xFE, 0x00):
            body = Self.fixtureIDReply
        case (0xFE, 0x01):
            body = withUnsafeBytes(of: UInt32(definition.count).littleEndian, Array.init)
        case (0xFE, 0x02):
            let block = report[2..<6].enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
            body = Array(definition.dropFirst(block * 32).prefix(32))
        case (0x11, _):
            body = [0x11, UInt8(layers)]
        case (0x12, _):
            let offset = Int(report[1]) << 8 | Int(report[2])
            body = Array(report.prefix(4)) + keymap.dropFirst(offset).prefix(Int(report[3]))
        default:
            body = [0xFF]
        }
        return body + [UInt8](repeating: 0, count: 32 - body.count)
    }
}
