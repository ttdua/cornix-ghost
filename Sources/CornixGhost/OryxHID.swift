import Foundation
import IOKit.hid

protocol OryxHIDDelegate: AnyObject {
    func oryxHID(_ hid: OryxHID, didChange state: OryxHID.State)
    func oryxHID(_ hid: OryxHID, layerChanged layer: Int)
    func oryxHID(_ hid: OryxHID, keyAtRow row: Int, col: Int, pressed: Bool)
}

/// Speaks the Oryx raw-HID protocol built into ZSA firmware (the same feed that
/// Keymapp's live view and Oryx "live training" use). Once paired, the board
/// streams layer changes and key down/up events with their matrix positions.
///
/// Protocol reference: zsa/qmk_firmware keyboards/zsa/common/oryx.{h,c}
final class OryxHID {
    enum State: Equatable {
        case searching                  // no Voyager raw-HID interface present
        case busy(serial: String?)      // present, but another app (Keymapp) holds it exclusively
        case connected(serial: String?)
        case paused(serial: String?)    // released on purpose so Keymapp can use it
        case failed(String)

        var serial: String? {
            switch self {
            case .busy(let s), .connected(let s), .paused(let s): return s
            case .searching, .failed: return nil
            }
        }
    }

    private enum Command: UInt8 {
        case getFirmwareVersion = 0x00
        case pairingInit = 0x01
        case getProtocolVersion = 0xFE
    }

    private enum Event: UInt8 {
        case firmwareVersion = 0x00
        case pairingSuccess = 0x04
        case layer = 0x05
        case keyDown = 0x06
        case keyUp = 0x07
        case protocolVersion = 0xFE
        case error = 0xFF
    }

    static let vendorID = 0x3297      // ZSA Technology Labs
    static let rawUsagePage = 0xFF60  // QMK raw HID
    static let rawUsage = 0x61
    static let reportSize = 32
    private static let exclusiveAccess = IOReturn(bitPattern: 0xE000_02C5) // kIOReturnExclusiveAccess

    weak var delegate: OryxHIDDelegate?

    private(set) var state: State = .searching {
        didSet {
            guard state != oldValue else { return }
            Log.debug("HID state: \(state)")
            delegate?.oryxHID(self, didChange: state)
        }
    }

    private(set) var protocolVersion: UInt8?
    /// USB product name of the attached board ("Voyager", "Moonlander Mark I", ...).
    private(set) var productName: String?

    private let manager: IOHIDManager
    private var device: IOHIDDevice?
    private let inputBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
    private var pollTimer: Timer?
    private var keepAliveTimer: Timer?
    private var isPaused = false

    private var context: UnsafeMutableRawPointer { Unmanaged.passUnretained(self).toOpaque() }

    init() {
        manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    }

    deinit {
        inputBuffer.deallocate()
    }

    func start() {
        let matching: [String: Any] = [
            kIOHIDVendorIDKey: Self.vendorID,
            kIOHIDPrimaryUsagePageKey: Self.rawUsagePage,
            kIOHIDPrimaryUsageKey: Self.rawUsage,
        ]
        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { ctx, _, _, _ in
            guard let ctx else { return }
            let hid = Unmanaged<OryxHID>.fromOpaque(ctx).takeUnretainedValue()
            DispatchQueue.main.async { hid.attach() }
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, { ctx, _, _, device in
            guard let ctx else { return }
            Unmanaged<OryxHID>.fromOpaque(ctx).takeUnretainedValue().removed(device)
        }, context)
        // Common modes so events keep flowing while the status-bar menu is open.
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        // Deliberately no IOHIDManagerOpen: devices are opened one by one (non-exclusively)
        // so that pausing really releases the keyboard for Keymapp.

        attach()
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.attach() }
        RunLoop.main.add(timer, forMode: .common)
        pollTimer = timer
    }

    /// Stop listening and close the device so Keymapp can grab it.
    func setPaused(_ paused: Bool) {
        isPaused = paused
        if paused {
            let serial = state.serial ?? currentSerial()
            detach(close: true)
            state = .paused(serial: serial)
        } else {
            state = .searching
            attach()
        }
    }

    func reconnect() {
        detach(close: true)
        isPaused = false
        state = .searching
        attach()
    }

    // MARK: Device lifecycle

    private func currentDevice() -> IOHIDDevice? {
        (IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>)?.first
    }

    private func currentSerial() -> String? {
        currentDevice().flatMap { IOHIDDeviceGetProperty($0, kIOHIDSerialNumberKey as CFString) as? String }
    }

    private func attach() {
        guard device == nil, !isPaused else { return }
        guard let candidate = currentDevice() else {
            state = .searching
            return
        }
        let serial = IOHIDDeviceGetProperty(candidate, kIOHIDSerialNumberKey as CFString) as? String
        productName = IOHIDDeviceGetProperty(candidate, kIOHIDProductKey as CFString) as? String
        let result = IOHIDDeviceOpen(candidate, IOOptionBits(kIOHIDOptionsTypeNone))

        switch result {
        case kIOReturnSuccess:
            device = candidate
            // The device inherits the manager's run-loop scheduling.
            IOHIDDeviceRegisterInputReportCallback(candidate, inputBuffer, 64, { ctx, _, _, _, _, report, length in
                guard let ctx else { return }
                let bytes = Array(UnsafeBufferPointer(start: report, count: length))
                Unmanaged<OryxHID>.fromOpaque(ctx).takeUnretainedValue().handle(bytes)
            }, context)
            state = .connected(serial: serial)
            send(.pairingInit)
            send(.getProtocolVersion)
            startKeepAlive()
        case Self.exclusiveAccess:
            state = .busy(serial: serial)
        default:
            state = .failed(String(format: "IOHIDDeviceOpen error 0x%08X", UInt32(bitPattern: result)))
        }
    }

    private func removed(_ removedDevice: IOHIDDevice) {
        guard let device, CFEqual(device, removedDevice) else { return }
        detach(close: false)
        state = .searching
    }

    private func detach(close: Bool) {
        keepAliveTimer?.invalidate()
        keepAliveTimer = nil
        guard let device else { return }
        IOHIDDeviceRegisterInputReportCallback(device, inputBuffer, 64, nil, nil)
        if close { IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone)) }
        self.device = nil
    }

    /// The firmware drops pairing if a report fails to send; re-pairing is harmless,
    /// so do it periodically to recover from sleep/wake and USB hiccups.
    private func startKeepAlive() {
        keepAliveTimer?.invalidate()
        let timer = Timer(timeInterval: 20, repeats: true) { [weak self] _ in self?.send(.pairingInit) }
        RunLoop.main.add(timer, forMode: .common)
        keepAliveTimer = timer
    }

    // MARK: Protocol

    private func send(_ command: Command) {
        guard let device else { return }
        var packet = [UInt8](repeating: 0, count: Self.reportSize)
        packet[0] = command.rawValue
        let result = IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, 0, packet, packet.count)
        Log.debug(String(format: "OUT %02x -> 0x%08X", command.rawValue, UInt32(bitPattern: result)))
        if result != kIOReturnSuccess {
            // Drop the handle; the poll timer will try again in a moment.
            detach(close: true)
            state = .searching
        }
    }

    private func handle(_ bytes: [UInt8]) {
        guard bytes.count >= 3, let event = Event(rawValue: bytes[0]) else { return }
        switch event {
        case .layer:
            Log.debug("IN layer \(bytes[1])")
            delegate?.oryxHID(self, layerChanged: Int(bytes[1]))
        case .keyDown, .keyUp:
            // Payload is [event, col, row, stop]
            let col = Int(bytes[1]), row = Int(bytes[2])
            Log.debug("IN key \(event == .keyDown ? "down" : "up  ") row \(row) col \(col)")
            delegate?.oryxHID(self, keyAtRow: row, col: col, pressed: event == .keyDown)
        case .pairingSuccess:
            Log.debug("IN paired")
        case .protocolVersion:
            protocolVersion = bytes[1]
            Log.debug("IN protocol v\(bytes[1])")
        case .firmwareVersion:
            let text = bytes.dropFirst().prefix { $0 != 0 && $0 != 0xFE }
            Log.debug("IN firmware \(String(decoding: text, as: UTF8.self))")
        case .error:
            Log.debug("IN error code \(bytes[1])")
        }
    }
}
