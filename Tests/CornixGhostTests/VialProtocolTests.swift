import Foundation
import Testing
@testable import CornixGhost

@Suite struct VialProtocolTests {
    private func zeros(_ n: Int) -> [UInt8] { [UInt8](repeating: 0, count: n) }

    @Test func definitionBlockEncoding() {
        #expect(VialProtocol.definitionBlockCommand(258) == [0xFE, 0x02, 0x02, 0x01, 0x00, 0x00] + zeros(26))
    }

    @Test func keymapReadEncoding() throws {
        #expect(try VialProtocol.keymapReadCommand(offset: 56, length: 28) == [0x12, 0x00, 0x38, 0x1C] + zeros(28))
    }

    @Test func simpleCommands() {
        #expect(VialProtocol.keyboardIDCommand() == [0xFE, 0x00] + zeros(30))
        #expect(VialProtocol.definitionSizeCommand() == [0xFE, 0x01] + zeros(30))
        #expect(VialProtocol.layerCountCommand() == [0x11] + zeros(31))
    }

    @Test func parsesCornixUID() throws {
        let reply: [UInt8] = [0x06, 0, 0, 0, 0xb9, 0xbc, 0x09, 0xb2, 0x9d, 0x37, 0x4c, 0xea] + zeros(20)
        let id = try VialProtocol.parseKeyboardID(reply)
        #expect(id.version == 6)
        #expect(id.uid == "ea4c379db209bcb9")
    }

    @Test func shortReplyThrows() {
        #expect(throws: VialProtocol.Failure.self) {
            try VialProtocol.parseKeyboardID([UInt8](repeating: 1, count: 11))
        }
    }

    @Test func parsesSizeAndLayerCount() throws {
        #expect(try VialProtocol.parseDefinitionSize([0xF8, 0x02, 0, 0] + zeros(28)) == 760)
        #expect(try VialProtocol.parseLayerCount([0x11, 10] + zeros(30)) == 10)
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.parseLayerCount([0x11]) }
    }

    @Test func parsesMatrixSize() throws {
        let size = try VialProtocol.matrixSize(definition: Fixtures.definition())
        #expect(size.rows == 8)
        #expect(size.cols == 7)
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.matrixSize(definition: Data("{}".utf8)) }
    }

    @Test func chunksOfKeymap() {
        let chunks = VialProtocol.chunks(total: 1120, size: 28)
        #expect(chunks.count == 40)
        #expect(chunks.first?.offset == 0 && chunks.first?.length == 28)
        #expect(chunks.last?.offset == 1092 && chunks.last?.length == 28)
        let odd = VialProtocol.chunks(total: 30, size: 28)
        #expect(odd.map(\.length) == [28, 2])
    }

    /// `cornix-vial-definition.xz` is a stand-in: the JSON fixture compressed with `xz -k -c`,
    /// not a capture from the keyboard. The comparison is on parsed JSON, not bytes.
    @Test func definitionRoundTrip() throws {
        let url = Fixtures.directory.appendingPathComponent("cornix-vial-definition.xz")
        let compressed = [UInt8](try Data(contentsOf: url))
        let blocks = stride(from: 0, to: compressed.count + 5, by: 32).map { start -> [UInt8] in
            var block = Array(compressed.dropFirst(start).prefix(32))
            block += zeros(32 - block.count)
            return block
        }
        let assembled = VialProtocol.assembleDefinition(blocks: blocks, size: compressed.count)
        #expect(assembled == compressed)
        let decoded = try VialProtocol.decompress(assembled)
        let actual = try JSONSerialization.jsonObject(with: decoded) as? NSDictionary
        let expected = try JSONSerialization.jsonObject(with: Fixtures.definition()) as? NSDictionary
        #expect(actual != nil && actual == expected)
    }

    /// 1,100,000 zero bytes compressed with xz: decodes past the 1 MiB cap.
    private static let oversizedXZ = "/Td6WFoAAATm1rRGBMDpAeCRQyEBFgAAAAAAAE9kN7jwyN8A4V0AAG/9//+jt/9HPkgVcjlhUbiSKOajhgf57uQegtMvxTo8AUuxfsmKik0vow3Zf6bjjCMRU+BZGMV1iuJ3+LaUfwxqwN50SWTi6VxTsgTY90QMq18NbUbp5cN2iLeWV6y2TeFpHW/7S4gQbELLiD9cAI/QTq8mKJRxHz2PJOFwnqcjX+woy4XRlZiKfiqR8id19xnABphNmP3Yr9WQD8QlU/j1kTYxBaWw7m/BcE1HDNGREaqtYB26zrEnGFxZhulmUli+6XasWeTlWwUI+cfarfz7Uit0zR5bIEL5wSRhIgAAAAAAAJG31XynjEbAAAGFAuCRQwDvjRIGscRn+wIAAAAABFla"

    @Test func oversizedOutputThrows() throws {
        let compressed = [UInt8](try #require(Data(base64Encoded: Self.oversizedXZ)))
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.decompress(compressed) }
    }

    @Test func keymapReadBoundsThrow() {
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.keymapReadCommand(offset: -1, length: 28) }
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.keymapReadCommand(offset: 0x10000, length: 28) }
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.keymapReadCommand(offset: 0, length: 0) }
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.keymapReadCommand(offset: 0, length: 29) }
        #expect((try? VialProtocol.keymapReadCommand(offset: 0xFFFF, length: 1)) != nil)
    }

    @Test func hugeMatrixRejected() throws {
        for (rows, cols) in [(256, 7), (8, 256), (Int.max, Int.max), (0, 7)] {
            let json = Data(#"{"matrix":{"rows":\#(rows),"cols":\#(cols)}}"#.utf8)
            #expect(throws: VialProtocol.Failure.badDefinition) { try VialProtocol.matrixSize(definition: json) }
        }
        let edge = Data(#"{"matrix":{"rows":255,"cols":255}}"#.utf8)
        let size = try VialProtocol.matrixSize(definition: edge)
        #expect(size.rows == 255 && size.cols == 255)
    }

    @Test func garbageThrows() {
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.decompress(Array(repeating: 0xAB, count: 64)) }
        #expect(throws: VialProtocol.Failure.self) { try VialProtocol.decompress([]) }
    }
}

@Suite struct VialLiveProtocolTests {
    private func padded(_ bytes: [UInt8]) -> [UInt8] { bytes + [UInt8](repeating: 0, count: 32 - bytes.count) }

    @Test func liveCommandEncoding() {
        #expect(VialProtocol.unlockStatusCommand() == padded([0xFE, 0x05]))
        #expect(VialProtocol.unlockStartCommand() == padded([0xFE, 0x06]))
        #expect(VialProtocol.unlockPollCommand() == padded([0xFE, 0x07]))
        #expect(VialProtocol.lockCommand() == padded([0xFE, 0x08]))
        #expect(VialProtocol.matrixCommand() == padded([0x02, 0x03]))
    }

    @Test func unlockStatusWithEmptySlots() throws {
        let status = try VialProtocol.parseUnlockStatus(padded([0x00, 0x00, 0x01, 0x01, 0x01, 0x02]) .enumerated().map { $0.offset >= 6 ? 0xFF : $0.element })
        #expect(status == .init(unlocked: false, inProgress: false, keys: [.init(row: 1, col: 1), .init(row: 1, col: 2)]))
    }

    @Test func unlockStatusSkipsPairsWithEitherByteFF() throws {
        let reply = padded([0x01, 0x01, 0x00, 0xFF, 0xFF, 0x03, 0x02, 0x04])
        let status = try VialProtocol.parseUnlockStatus(reply.enumerated().map { $0.offset >= 8 ? 0xFF : $0.element })
        #expect(status.keys == [.init(row: 2, col: 4)])
        #expect(status.unlocked && status.inProgress)
    }

    @Test func unlockFlagsTrueOnlyForOne() throws {
        let status = try VialProtocol.parseUnlockStatus([0x02, 0x7F])
        #expect(!status.unlocked && !status.inProgress)
        #expect(throws: VialProtocol.Failure.shortReply) { try VialProtocol.parseUnlockStatus([0x01]) }
        #expect(throws: VialProtocol.Failure.shortReply) { try VialProtocol.parseUnlockStatus([]) }
    }

    @Test func unlockPollParses() throws {
        #expect(try VialProtocol.parseUnlockPoll(padded([0x00, 0x01, 0x06])) == .init(unlocked: false, inProgress: true, remaining: 6))
        #expect(try VialProtocol.parseUnlockPoll([0x01, 0x00, 0x00]).unlocked)
        #expect(throws: VialProtocol.Failure.shortReply) { try VialProtocol.parseUnlockPoll([0x00, 0x01]) }
    }

    @Test func cornixMatrix() throws {
        let pressed = try VialProtocol.decodeMatrix(padded([0x02, 0x03, 0x00, 0x06]), rows: 8, cols: 7)
        #expect(pressed == [.init(row: 1, col: 1), .init(row: 1, col: 2)])
    }

    @Test func wideMatrixUsesLastByteForLowColumns() throws {
        // cols 10: 2 bytes per row; cols 0-7 in the second byte, 8-9 in the first.
        let pressed = try VialProtocol.decodeMatrix(padded([0x02, 0x03, 0x02, 0x01]), rows: 2, cols: 10)
        #expect(pressed == [.init(row: 0, col: 0), .init(row: 0, col: 9)])
    }

    @Test func allZeroMatrixIsEmpty() throws {
        #expect(try VialProtocol.decodeMatrix(padded([0x02, 0x03]), rows: 8, cols: 7).isEmpty)
    }

    @Test func truncatedMatrixThrows() {
        #expect(throws: VialProtocol.Failure.shortReply) { try VialProtocol.decodeMatrix([0x02, 0x03, 0x00], rows: 8, cols: 7) }
    }
}
