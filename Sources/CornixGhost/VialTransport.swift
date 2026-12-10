import Foundation
import IOKit.hid

/// IOKit raw HID source for Vial keyboards (usage page `0xFF60`, usage `0x61`).
///
/// The manager, the open device and every callback run on the transport's own serial queue
/// (`IOHIDManagerSetDispatchQueue`): no run loop, no main thread, no timers except one per exchange.
/// All callbacks are registered on the manager before activation, as IOKit requires with a dispatch
/// queue; input reports reach only the opened device. `onEvent` is called on that queue.
///
/// Lifetime: create one transport and keep it for the app's lifetime. IOKit callbacks hold an
/// unretained pointer to it, and `IOHIDManagerCancel` does not stop a callback already queued, so
/// releasing the transport while devices are active is unsafe; `deinit` only cancels best-effort.
/// `onEvent`'s getter and `open(id:)` block on the queue and must not be called from it.
final class VialTransport: VialDeviceSource, @unchecked Sendable {
    private static let usagePage = 0xFF60
    private static let usage = 0x61

    private let queue: DispatchQueue
    private let manager: IOHIDManager
    private var devices = DeviceRegistry<IOHIDDevice>()
    private var opened: OpenDevice?
    private var handler: ((VialTransportEvent) -> Void)?

    init(queue: DispatchQueue = DispatchQueue(label: "CornixGhost.VialTransport")) {
        self.queue = queue
        manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching = [kIOHIDPrimaryUsagePageKey: Self.usagePage, kIOHIDPrimaryUsageKey: Self.usage] as CFDictionary
        IOHIDManagerSetDeviceMatching(manager, matching)
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { context, _, _, device in
            guard let context else { return }
            Unmanaged<VialTransport>.fromOpaque(context).takeUnretainedValue().attached(device)
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, { context, _, _, device in
            guard let context else { return }
            Unmanaged<VialTransport>.fromOpaque(context).takeUnretainedValue().removed(device)
        }, context)
        IOHIDManagerRegisterInputReportCallback(manager, { context, _, sender, _, _, report, length in
            guard let context, let sender else { return }
            let bytes = Array(UnsafeBufferPointer(start: report, count: length))
            Unmanaged<VialTransport>.fromOpaque(context).takeUnretainedValue().received(bytes, from: sender)
        }, context)
        IOHIDManagerSetDispatchQueue(manager, queue)
        // The manager-level input-report callback only fires once the manager is open (verified on a real Cornix:
        // without this every exchange times out). Opening before activation; the keyboard itself stays shared.
        IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerActivate(manager)
    }

    deinit {
        // Callbacks hold an unretained pointer to self; stop them before it dangles.
        IOHIDManagerCancel(manager)
        // Keep the manager alive until events already queued have run (IOKit's release rule).
        let manager = manager
        queue.async { [opened] in
            opened?.closeDevice()
            withExtendedLifetime(manager) {}
        }
    }

    var onEvent: ((VialTransportEvent) -> Void)? {
        get {
            dispatchPrecondition(condition: .notOnQueue(queue))
            return queue.sync { handler }
        }
        set {
            queue.async { [self] in
                handler = newValue
                for (id, device) in devices.all { handler?(.attached(Self.descriptor(id: id, device: device))) }
            }
        }
    }

    func open(id: String) throws -> VialDevice {
        dispatchPrecondition(condition: .notOnQueue(queue))
        return try queue.sync {
            closeOpened()
            guard let device = devices.device(id: id) else { throw VialTransportError.unplugged }
            let handle = try OpenDevice(id: id, device: device, queue: queue)
            opened = handle
            return handle
        }
    }

    func close() {
        queue.async { [self] in closeOpened() }
    }

    /// Maps IOKit device properties to a descriptor: `Transport` "USB" is USB, anything else Bluetooth.
    static func descriptor(id: String, properties: [String: Any]) -> VialDescriptor {
        let isUSB = properties[kIOHIDTransportKey] as? String == kIOHIDTransportUSBValue
        return VialDescriptor(
            id: id,
            product: properties[kIOHIDProductKey] as? String ?? "",
            transport: isUSB ? .usb : .bluetooth,
            uid: nil
        )
    }

    // MARK: Manager callbacks (on `queue`)

    private func attached(_ device: IOHIDDevice) {
        let id = Self.registryID(device)
        guard devices.insert(id: id, device: device) else { return }
        handler?(.attached(Self.descriptor(id: id, device: device)))
    }

    private func removed(_ device: IOHIDDevice) {
        // The registry ID of a device that was just unplugged reads back as 0: match by object, use the recorded ID.
        guard let id = devices.remove(device: device) else { return }
        if opened?.id == id { closeOpened() }
        handler?(.detached(id: id))
    }

    private func received(_ report: [UInt8], from sender: UnsafeMutableRawPointer) {
        guard let opened, Unmanaged.passUnretained(opened.device).toOpaque() == sender else { return }
        opened.gate.deliver(report)
    }

    private func closeOpened() {
        opened?.closeDevice()
        opened = nil
    }

    private static func registryID(_ device: IOHIDDevice) -> String {
        var entryID: UInt64 = 0
        IORegistryEntryGetRegistryEntryID(IOHIDDeviceGetService(device), &entryID)
        return String(entryID)
    }

    private static func descriptor(id: String, device: IOHIDDevice) -> VialDescriptor {
        let properties = [kIOHIDProductKey, kIOHIDTransportKey].reduce(into: [String: Any]()) { result, key in
            result[key] = IOHIDDeviceGetProperty(device, key as CFString)
        }
        return descriptor(id: id, properties: properties)
    }
}

/// One non-exclusively opened raw HID device. Exchanges go through an `ExchangeGate` on the transport
/// queue; closing (or unplugging) fails the pending and later exchanges with `.unplugged`.
private final class OpenDevice: VialDevice, @unchecked Sendable {
    let id: String
    let device: IOHIDDevice
    let gate: ExchangeGate
    private let queue: DispatchQueue
    private var isClosed = false

    /// Must be called on `queue`.
    init(id: String, device: IOHIDDevice, queue: DispatchQueue) throws {
        dispatchPrecondition(condition: .onQueue(queue))
        let result = IOHIDDeviceOpen(device, IOOptionBits(kIOHIDOptionsTypeNone))
        guard result == kIOReturnSuccess else { throw VialTransportError.openFailed(result) }
        self.id = id
        self.device = device
        self.queue = queue
        gate = ExchangeGate(queue: queue)
    }

    /// Must be called on `queue`.
    func closeDevice() {
        dispatchPrecondition(condition: .onQueue(queue))
        guard !isClosed else { return }
        isClosed = true
        IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone))
        gate.failAll(VialTransportError.unplugged)
    }

    func exchange(_ report: [UInt8], timeout: Duration) async throws -> [UInt8] {
        let size = VialProtocol.reportSize
        let padded = Array((report + [UInt8](repeating: 0, count: size)).prefix(size))
        return try await gate.run(timeout: timeout, send: { [self] in
            guard !isClosed else { throw VialTransportError.unplugged }
            let result = IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, 0, padded, padded.count)
            guard result == kIOReturnSuccess else { throw VialTransportError.writeFailed(result) }
        }, accepts: { VialReplyMatch.isReply($0, to: padded) })
    }
}
