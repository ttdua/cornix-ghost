import Foundation
import IOKit

/// One Vial raw HID endpoint: strictly request/response with 32-byte reports.
protocol VialDevice: Sendable {
    /// Sends `report` (padded to 32 bytes) and returns the reply, or throws `VialTransportError`.
    func exchange(_ report: [UInt8], timeout: Duration) async throws -> [UInt8]
}

enum VialTransportError: Error, Equatable {
    case timeout
    case unplugged
    case openFailed(IOReturn)
    case writeFailed(IOReturn)
}

enum ConnectionKind: Equatable, Sendable {
    case usb
    case bluetooth
}

struct VialDescriptor: Equatable, Sendable {
    /// IORegistry entry ID of the HID service, stable while the device stays attached.
    let id: String
    let product: String
    let transport: ConnectionKind
    /// Known only after `VialClient.identify()`.
    let uid: String?
}

enum VialTransportEvent: Equatable, Sendable {
    case attached(VialDescriptor)
    case detached(id: String)
}

/// Lists Vial raw HID devices and opens one at a time.
protocol VialDeviceSource: AnyObject {
    /// Called on the source's own queue; setting it replays `.attached` for devices already present.
    var onEvent: ((VialTransportEvent) -> Void)? { get set }
    /// Opens the device non-exclusively, closing any device opened before.
    func open(id: String) throws -> VialDevice
    /// Closes the open device; its pending and later exchanges fail with `.unplugged`.
    func close()
}

/// Which input reports can answer a request. VIA commands (`02 03`, `11`, `12`) echo their header;
/// Vial `FE xx` replies carry no echo, so any report is accepted for them; stale ones are
/// handled by `ExchangeGate`'s post-timeout quarantine.
enum VialReplyMatch {
    static func isReply(_ reply: [UInt8], to request: [UInt8]) -> Bool {
        switch request.first {
        case 0x11: return reply.first == 0x11
        case 0x12: return VialProtocol.echoesKeymapRead(reply, command: request)
        case 0x02: return reply.count >= 2 && reply[0] == 0x02 && reply[1] == request[1]
        default: return true
        }
    }
}
