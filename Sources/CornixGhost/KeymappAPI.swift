import Darwin
import Foundation

/// Minimal client for Keymapp's local gRPC API (enable it in Keymapp → Settings → API).
///
/// Keymapp opens the keyboard exclusively while it is connected, so the ghost asks it to
/// disconnect (and later to reconnect) instead of quitting it. The API is gRPC over HTTP/2
/// on a unix socket; only a handful of unary calls are needed, so this speaks just enough
/// HTTP/2 + protobuf to do that without pulling in grpc-swift.
///
/// Service definition: https://github.com/zsa/kontroll/blob/main/proto/keymapp.proto
enum KeymappAPI {
    struct Status: CustomStringConvertible {
        var keymappVersion: String?
        var keyboardName: String?
        var firmwareVersion: String?
        var currentLayer: Int?

        var isKeyboardConnected: Bool { keyboardName != nil }
        var description: String {
            "Keymapp \(keymappVersion ?? "?"), keyboard: \(keyboardName ?? "none") \(firmwareVersion ?? "") layer \(currentLayer.map(String.init) ?? "-")"
        }
    }

    enum APIError: LocalizedError {
        case unavailable
        case connectFailed(Int32)
        case io(String)
        case timeout
        case protocolError(String)

        var errorDescription: String? {
            switch self {
            case .unavailable: return "Keymapp API socket not found (is the API enabled in Keymapp?)"
            case .connectFailed(let code): return "Couldn't connect to Keymapp (\(String(cString: strerror(code))))"
            case .io(let what): return "Keymapp API I/O error: \(what)"
            case .timeout: return "Keymapp API timed out"
            case .protocolError(let what): return "Keymapp API error: \(what)"
            }
        }
    }

    static var socketPath: String {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/.keymapp/keymapp.sock").path
    }

    static var isAvailable: Bool { FileManager.default.fileExists(atPath: socketPath) }

    private static let queue = DispatchQueue(label: "voyager-ghost.keymapp-api")

    // MARK: Calls

    static func status() throws -> Status {
        let reply = try call("GetStatus")
        var status = Status()
        for field in ProtoReader.fields(reply) {
            switch (field.number, field.value) {
            case (1, .bytes(let b)): status.keymappVersion = String(decoding: b, as: UTF8.self)
            case (2, .bytes(let b)):
                for kb in ProtoReader.fields(b) {
                    switch (kb.number, kb.value) {
                    case (1, .bytes(let s)): status.keyboardName = String(decoding: s, as: UTF8.self)
                    case (2, .bytes(let s)): status.firmwareVersion = String(decoding: s, as: UTF8.self)
                    case (3, .varint(let v)): status.currentLayer = Int(Int32(truncatingIfNeeded: v))
                    default: break
                    }
                }
                if status.keyboardName == nil { status.keyboardName = "keyboard" }
            default: break
            }
        }
        return status
    }

    /// Asks Keymapp to let go of the keyboard.
    @discardableResult
    static func disconnectKeyboard() throws -> Bool {
        success(try call("DisconnectKeyboard"))
    }

    /// Asks Keymapp to reconnect to the first keyboard it finds.
    @discardableResult
    static func connectAnyKeyboard() throws -> Bool {
        success(try call("ConnectAnyKeyboard"))
    }

    static func async<T>(_ work: @escaping () throws -> T, completion: @escaping (Result<T, Error>) -> Void) {
        queue.async {
            let result = Result { try work() }
            DispatchQueue.main.async { completion(result) }
        }
    }

    private static func success(_ reply: Data) -> Bool {
        for field in ProtoReader.fields(reply) where field.number == 1 {
            if case .varint(let v) = field.value { return v != 0 }
        }
        return false
    }

    // MARK: gRPC over HTTP/2 (prior knowledge, single stream)

    static func call(_ method: String, message: Data = Data(), timeout: TimeInterval = 2) throws -> Data {
        guard isAvailable else { throw APIError.unavailable }
        let socket = try UnixSocket(path: socketPath, timeout: timeout)
        defer { socket.close() }

        var out = Data("PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n".utf8)
        out += frame(type: 0x4, flags: 0, stream: 0, payload: Data()) // SETTINGS
        out += frame(type: 0x1, flags: 0x4, stream: 1,                // HEADERS, END_HEADERS
                     payload: headerBlock(path: "/api.KeyboardService/\(method)"))
        var body = Data([0]) // not compressed
        body += bigEndian32(UInt32(message.count))
        body += message
        out += frame(type: 0x0, flags: 0x1, stream: 1, payload: body) // DATA, END_STREAM
        try socket.write(out)

        var response = Data()
        while true {
            let f = try socket.readFrame()
            switch f.type {
            case 0x4 where f.flags & 0x1 == 0: // SETTINGS -> ACK
                try socket.write(frame(type: 0x4, flags: 0x1, stream: 0, payload: Data()))
            case 0x6 where f.flags & 0x1 == 0: // PING -> ACK
                try socket.write(frame(type: 0x6, flags: 0x1, stream: 0, payload: f.payload))
            case 0x0 where f.stream == 1:     // DATA
                var payload = f.payload
                if f.flags & 0x8 != 0, let pad = payload.first { // PADDED
                    payload = payload.dropFirst().dropLast(Int(pad))
                }
                response += payload
                if f.flags & 0x1 != 0 { return try unwrap(response) }
            case 0x1 where f.stream == 1 && f.flags & 0x1 != 0: // trailers (END_STREAM)
                if response.isEmpty { throw APIError.protocolError("\(method) returned no message") }
                return try unwrap(response)
            case 0x3 where f.stream == 1:
                throw APIError.protocolError("stream reset")
            case 0x7:
                throw APIError.protocolError("connection closed by Keymapp (GOAWAY)")
            default:
                continue
            }
        }
    }

    private static func unwrap(_ data: Data) throws -> Data {
        let bytes = [UInt8](data)
        guard bytes.count >= 5 else { throw APIError.protocolError("short gRPC message") }
        let length = Int(bytes[1]) << 24 | Int(bytes[2]) << 16 | Int(bytes[3]) << 8 | Int(bytes[4])
        guard bytes.count >= 5 + length else { throw APIError.protocolError("truncated gRPC message") }
        return Data(bytes[5..<(5 + length)])
    }

    private static func frame(type: UInt8, flags: UInt8, stream: UInt32, payload: Data) -> Data {
        var d = Data()
        let n = payload.count
        d += [UInt8(n >> 16 & 0xFF), UInt8(n >> 8 & 0xFF), UInt8(n & 0xFF), type, flags]
        d += bigEndian32(stream & 0x7FFF_FFFF)
        d += payload
        return d
    }

    private static func bigEndian32(_ v: UInt32) -> Data {
        Data([UInt8(v >> 24 & 0xFF), UInt8(v >> 16 & 0xFF), UInt8(v >> 8 & 0xFF), UInt8(v & 0xFF)])
    }

    // HPACK: static-table indexes and literals without indexing, no Huffman.
    private static func headerBlock(path: String) -> Data {
        var d = Data([0x83, 0x86])                            // :method POST, :scheme http
        d += literal(nameIndex: 4, value: path)               // :path
        d += literal(nameIndex: 1, value: "localhost")        // :authority
        d += literal(nameIndex: 31, value: "application/grpc") // content-type
        d += [0x00] + hpackString("te") + hpackString("trailers")
        return d
    }

    private static func literal(nameIndex: Int, value: String) -> Data {
        hpackInteger(nameIndex, prefixBits: 4, flags: 0x00) + hpackString(value)
    }

    private static func hpackString(_ s: String) -> Data {
        let bytes = Data(s.utf8)
        return hpackInteger(bytes.count, prefixBits: 7, flags: 0x00) + bytes
    }

    private static func hpackInteger(_ value: Int, prefixBits: Int, flags: UInt8) -> Data {
        let max = (1 << prefixBits) - 1
        if value < max { return Data([flags | UInt8(value)]) }
        var d = Data([flags | UInt8(max)])
        var rest = value - max
        while rest >= 128 {
            d.append(UInt8(rest % 128 + 128))
            rest /= 128
        }
        d.append(UInt8(rest))
        return d
    }
}

// MARK: - Unix socket

private final class UnixSocket {
    private let fd: Int32
    private var buffer = Data()

    struct Frame {
        let type: UInt8
        let flags: UInt8
        let stream: UInt32
        let payload: Data
    }

    init(path: String, timeout: TimeInterval) throws {
        fd = Darwin.socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw KeymappAPI.APIError.io("socket()") }

        var tv = timeval(tv_sec: Int(timeout), tv_usec: Int32((timeout - floor(timeout)) * 1_000_000))
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        var one: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, socklen_t(MemoryLayout<Int32>.size))

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let pathBytes = Array(path.utf8)
        let capacity = MemoryLayout.size(ofValue: addr.sun_path)
        guard pathBytes.count < capacity else {
            Darwin.close(fd)
            throw KeymappAPI.APIError.io("socket path too long")
        }
        withUnsafeMutableBytes(of: &addr.sun_path) { raw in
            raw.copyBytes(from: pathBytes)
            raw[pathBytes.count] = 0
        }
        addr.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)

        let result = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard result == 0 else {
            let code = errno
            Darwin.close(fd)
            throw KeymappAPI.APIError.connectFailed(code)
        }
    }

    func close() { Darwin.close(fd) }

    func write(_ data: Data) throws {
        var offset = 0
        let bytes = [UInt8](data)
        while offset < bytes.count {
            let n = bytes[offset...].withUnsafeBytes { Darwin.write(fd, $0.baseAddress, $0.count) }
            if n < 0 {
                throw errno == EAGAIN ? KeymappAPI.APIError.timeout : KeymappAPI.APIError.io("write")
            }
            offset += n
        }
    }

    func readFrame() throws -> Frame {
        try fill(9)
        let h = [UInt8](buffer.prefix(9))
        let length = Int(h[0]) << 16 | Int(h[1]) << 8 | Int(h[2])
        try fill(9 + length)
        let stream = (UInt32(h[5]) << 24 | UInt32(h[6]) << 16 | UInt32(h[7]) << 8 | UInt32(h[8])) & 0x7FFF_FFFF
        let payload = Data(buffer.dropFirst(9).prefix(length))
        buffer = Data(buffer.dropFirst(9 + length))
        return Frame(type: h[3], flags: h[4], stream: stream, payload: payload)
    }

    private func fill(_ count: Int) throws {
        var chunk = [UInt8](repeating: 0, count: 4096)
        while buffer.count < count {
            let n = Darwin.read(fd, &chunk, chunk.count)
            if n > 0 {
                buffer.append(contentsOf: chunk[0..<n])
            } else if n == 0 {
                throw KeymappAPI.APIError.io("connection closed")
            } else {
                throw errno == EAGAIN ? KeymappAPI.APIError.timeout : KeymappAPI.APIError.io("read")
            }
        }
    }
}

// MARK: - Protobuf (just enough to read replies)

enum ProtoReader {
    enum Value {
        case varint(UInt64)
        case bytes(Data)
        case fixed(UInt64)
    }

    struct Field {
        let number: Int
        let value: Value
    }

    static func fields(_ data: Data) -> [Field] {
        let b = [UInt8](data)
        var i = 0
        var out: [Field] = []

        func varint() -> UInt64? {
            var result: UInt64 = 0
            var shift: UInt64 = 0
            while i < b.count {
                let byte = b[i]
                i += 1
                result |= UInt64(byte & 0x7F) << shift
                if byte & 0x80 == 0 { return result }
                shift += 7
                if shift > 63 { return nil }
            }
            return nil
        }

        while i < b.count {
            guard let key = varint() else { break }
            let number = Int(key >> 3)
            switch key & 0x7 {
            case 0:
                guard let v = varint() else { return out }
                out.append(Field(number: number, value: .varint(v)))
            case 1:
                guard i + 8 <= b.count else { return out }
                out.append(Field(number: number, value: .fixed(b[i..<i + 8].reversed().reduce(0) { $0 << 8 | UInt64($1) })))
                i += 8
            case 2:
                guard let len = varint(), i + Int(len) <= b.count else { return out }
                out.append(Field(number: number, value: .bytes(Data(b[i..<i + Int(len)]))))
                i += Int(len)
            case 5:
                guard i + 4 <= b.count else { return out }
                out.append(Field(number: number, value: .fixed(b[i..<i + 4].reversed().reduce(0) { $0 << 8 | UInt64($1) })))
                i += 4
            default:
                return out
            }
        }
        return out
    }
}
