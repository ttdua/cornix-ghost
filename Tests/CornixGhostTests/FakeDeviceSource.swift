import Foundation
@testable import CornixGhost

/// A `VialDeviceSource` whose devices are `FakeVialDevice`s; counts opens and closes and lets tests plug and unplug.
final class FakeDeviceSource: VialDeviceSource, @unchecked Sendable {
    private let lock = NSLock()
    private var present: [VialDescriptor] = []
    private var makeDevice: () throws -> FakeVialDevice
    private var devices: [FakeVialDevice] = []
    private var handler: ((VialTransportEvent) -> Void)?
    private var opens = 0
    private var closes = 0
    private var closeSnapshots: [[[UInt8]]] = []
    private var closeWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []

    init(makeDevice: @escaping () throws -> FakeVialDevice = { try FakeVialDevice.cornix() }) {
        self.makeDevice = makeDevice
    }

    /// Devices opened so far, in order.
    var opened: [FakeVialDevice] { lock.withLock { devices } }
    var openCount: Int { lock.withLock { opens } }
    var closeCount: Int { lock.withLock { closes } }
    /// Every report sent to every device opened so far.
    var sentCount: Int { lock.withLock { devices }.reduce(0) { $0 + $1.sent.count } }

    var onEvent: ((VialTransportEvent) -> Void)? {
        get { lock.withLock { handler } }
        set {
            let replay = lock.withLock { () -> [VialDescriptor] in
                handler = newValue
                return present
            }
            for descriptor in replay { newValue?(.attached(descriptor)) }
        }
    }

    func open(id: String) throws -> VialDevice {
        let device = try lock.withLock { () throws -> FakeVialDevice in
            opens += 1
            let device = try makeDevice()
            devices.append(device)
            return device
        }
        return device
    }

    /// For each `close()`, every report sent to the devices opened so far at that moment.
    var sentAtClose: [[[UInt8]]] { lock.withLock { closeSnapshots } }

    func close() {
        let ready = lock.withLock { () -> [CheckedContinuation<Void, Never>] in
            closes += 1
            closeSnapshots.append(devices.flatMap(\.sent))
            let due = closeWaiters.filter { $0.count <= closes }.map(\.continuation)
            closeWaiters.removeAll { $0.count <= closes }
            return due
        }
        for continuation in ready { continuation.resume() }
    }

    /// Returns once `close()` has been called at least `count` times.
    func waitForClose(count: Int) async {
        await withCheckedContinuation { continuation in
            let ready = lock.withLock { () -> Bool in
                if closes >= count { return true }
                closeWaiters.append((count, continuation))
                return false
            }
            if ready { continuation.resume() }
        }
    }

    func plug(id: String = "1", product: String = "Cornix LP", transport: ConnectionKind = .usb) {
        let descriptor = VialDescriptor(id: id, product: product, transport: transport, uid: nil)
        let callback = lock.withLock { () -> ((VialTransportEvent) -> Void)? in
            present.append(descriptor)
            return handler
        }
        callback?(.attached(descriptor))
    }

    func unplug(id: String = "1") {
        let callback = lock.withLock { () -> ((VialTransportEvent) -> Void)? in
            present.removeAll { $0.id == id }
            return handler
        }
        callback?(.detached(id: id))
    }

    /// Devices for the next opens come from `make`.
    func setDevice(_ make: @escaping () throws -> FakeVialDevice) { lock.withLock { makeDevice = make } }
}
