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

    static let fixtureIDReply: [UInt8] = [0x06, 0, 0, 0, 0xb9, 0xbc, 0x09, 0xb2, 0x9d, 0x37, 0x4c, 0xea]

    private let queue = DispatchQueue(label: "FakeVialDevice")
    private let gate: ExchangeGate
    private let definition: [UInt8]
    private let keymap: [UInt8]
    private let layers: Int
    private let fault: Fault?
    private var sentReports: [[UInt8]] = []
    private var held: [UInt8]?
    private var blockedWaiters: [CheckedContinuation<Void, Never>] = []

    init(definitionXZ: Data, keymap: Data, layers: Int, fault: Fault? = nil) {
        gate = ExchangeGate(queue: queue)
        definition = [UInt8](definitionXZ)
        self.keymap = [UInt8](keymap)
        self.layers = layers
        self.fault = fault
    }

    /// The Cornix fixture: compressed definition, 10-layer keymap.
    static func cornix(fault: Fault? = nil) throws -> FakeVialDevice {
        let xz = try Data(contentsOf: Fixtures.directory.appendingPathComponent("cornix-vial-definition.xz"))
        return FakeVialDevice(definitionXZ: xz, keymap: try Fixtures.keymap(), layers: 10, fault: fault)
    }

    var sent: [[UInt8]] { queue.sync { sentReports } }

    func exchange(_ report: [UInt8], timeout: Duration) async throws -> [UInt8] {
        try await gate.run(timeout: timeout, send: { [self] in
            let index = sentReports.count
            sentReports.append(report)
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
                let reply = self.reply(to: report)
                queue.async { self.gate.deliver(reply) }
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

    private func reply(to report: [UInt8]) -> [UInt8] {
        let body: [UInt8]
        switch (report[0], report[1]) {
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
