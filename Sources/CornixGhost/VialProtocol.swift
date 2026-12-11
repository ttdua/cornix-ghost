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

    // MARK: Live commands

    static func unlockStatusCommand() -> [UInt8] { padded([0xFE, 0x05]) }
    static func unlockStartCommand() -> [UInt8] { padded([0xFE, 0x06]) }
    static func unlockPollCommand() -> [UInt8] { padded([0xFE, 0x07]) }
    static func lockCommand() -> [UInt8] { padded([0xFE, 0x08]) }
    static func matrixCommand() -> [UInt8] { padded([0x02, 0x03]) }

    struct UnlockStatus: Equatable, Sendable {
        let unlocked: Bool
        let inProgress: Bool
        let keys: [MatrixPosition]
    }

    struct UnlockPoll: Equatable, Sendable {
        let unlocked: Bool
        let inProgress: Bool
        let remaining: Int
    }

    /// `FE 05` reply: unlocked, in-progress, then (row, col) pairs; `0xFF` marks an empty slot.
    static func parseUnlockStatus(_ reply: [UInt8]) throws -> UnlockStatus {
        guard reply.count >= 2 else { throw Failure.shortReply }
        let keys = stride(from: 2, to: reply.count - 1, by: 2).compactMap { i -> MatrixPosition? in
            // Kept as separate statements: one ternary here makes Swift 6.3 give up type-checking.
            let row = reply[i]
            let col = reply[i + 1]
            if row == 0xFF || col == 0xFF { return nil }
            return MatrixPosition(row: Int(row), col: Int(col))
        }
        return UnlockStatus(unlocked: reply[0] == 1, inProgress: reply[1] == 1, keys: keys)
    }

    /// `FE 07` reply: unlocked, in-progress, seconds remaining.
    static func parseUnlockPoll(_ reply: [UInt8]) throws -> UnlockPoll {
        guard reply.count >= 3 else { throw Failure.shortReply }
        return UnlockPoll(unlocked: reply[0] == 1, inProgress: reply[1] == 1, remaining: Int(reply[2]))
    }

    /// `02 03` reply: after the 2-byte echo, `ceil(cols / 8)` bytes per row; columns 0-7 live in the row's last byte.
    static func decodeMatrix(_ reply: [UInt8], rows: Int, cols: Int) throws -> Set<MatrixPosition> {
        guard (1...maxMatrixSide).contains(rows), (1...maxMatrixSide).contains(cols) else { throw Failure.outOfRange }
        let rowBytes = (cols + 7) / 8
        guard reply.count >= 2 + rows * rowBytes else { throw Failure.shortReply }
        var pressed = Set<MatrixPosition>()
        for row in 0..<rows {
            let base = 2 + row * rowBytes
            for col in 0..<cols where reply[base + rowBytes - 1 - col / 8] & (1 << UInt8(col % 8)) != 0 {
                pressed.insert(MatrixPosition(row: row, col: col))
            }
        }
        return pressed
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
