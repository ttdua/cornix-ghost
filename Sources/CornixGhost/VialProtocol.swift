import Compression
import Foundation

/// Vial raw HID command encoding and reply parsing. Pure functions, no I/O.
enum VialProtocol {
    enum Failure: Error, Equatable {
        case shortReply
        case badDefinition
        case decompressFailed
        case outOfRange
    }

    static let reportSize = 32
    /// Largest keymap chunk one `12` reply carries (32 bytes minus the 4-byte echo).
    static let keymapChunk = 28
    private static let maxDecompressed = 1 << 20
    /// Vial addresses rows and columns with one byte.
    static let maxMatrixSide = 255

    // MARK: Commands

    static func keyboardIDCommand() -> [UInt8] { padded([0xFE, 0x00]) }
    static func definitionSizeCommand() -> [UInt8] { padded([0xFE, 0x01]) }
    static func layerCountCommand() -> [UInt8] { padded([0x11]) }

    static func definitionBlockCommand(_ n: UInt32) -> [UInt8] {
        padded([0xFE, 0x02] + withUnsafeBytes(of: n.littleEndian, Array.init))
    }

    static func keymapReadCommand(offset: Int, length: Int) throws -> [UInt8] {
        guard (0...0xFFFF).contains(offset), (1...keymapChunk).contains(length) else { throw Failure.outOfRange }
        return padded([0x12, UInt8(truncatingIfNeeded: offset >> 8), UInt8(truncatingIfNeeded: offset), UInt8(truncatingIfNeeded: length)])
    }

    // MARK: Replies

    static func parseKeyboardID(_ reply: [UInt8]) throws -> (version: Int, uid: String) {
        guard reply.count >= 12 else { throw Failure.shortReply }
        let version = reply[0..<4].enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
        let uid = reply[4..<12].reversed().map { String(format: "%02x", $0) }.joined()
        return (version, uid)
    }

    static func parseDefinitionSize(_ reply: [UInt8]) throws -> Int {
        guard reply.count >= 4 else { throw Failure.shortReply }
        return reply[0..<4].enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
    }

    /// True when `reply` echoes the 4-byte header (`12 hi lo n`) of the keymap read `command`.
    static func echoesKeymapRead(_ reply: [UInt8], command: [UInt8]) -> Bool {
        reply.count >= 4 && command.count >= 4 && reply.prefix(4).elementsEqual(command.prefix(4))
    }

    static func parseLayerCount(_ reply: [UInt8]) throws -> Int {
        guard reply.count >= 2 else { throw Failure.shortReply }
        return Int(reply[1])
    }

    static func matrixSize(definition: Data) throws -> (rows: Int, cols: Int) {
        guard let object = try? JSONSerialization.jsonObject(with: definition) as? [String: Any],
              let matrix = object["matrix"] as? [String: Any],
              let rows = matrix["rows"] as? Int, let cols = matrix["cols"] as? Int,
              (1...maxMatrixSide).contains(rows), (1...maxMatrixSide).contains(cols)
        else { throw Failure.badDefinition }
        return (rows, cols)
    }

    // MARK: Buffers

    static func chunks(total: Int, size: Int) -> [(offset: Int, length: Int)] {
        guard total > 0, size > 0 else { return [] }
        return stride(from: 0, to: total, by: size).map { ($0, min(size, total - $0)) }
    }

    static func assembleDefinition(blocks: [[UInt8]], size: Int) -> [UInt8] {
        Array(blocks.joined().prefix(size))
    }

    static func decompress(_ input: [UInt8]) throws -> Data {
        guard !input.isEmpty else { throw Failure.decompressFailed }
        let out = UnsafeMutablePointer<UInt8>.allocate(capacity: maxDecompressed)
        defer { out.deallocate() }
        let n = compression_decode_buffer(out, maxDecompressed, input, input.count, nil, COMPRESSION_LZMA)
        // n == cap means the output may have been truncated.
        guard n > 0, n < maxDecompressed else { throw Failure.decompressFailed }
        return Data(bytes: out, count: n)
    }

    private static func padded(_ bytes: [UInt8]) -> [UInt8] {
        bytes + [UInt8](repeating: 0, count: reportSize - bytes.count)
    }
}
