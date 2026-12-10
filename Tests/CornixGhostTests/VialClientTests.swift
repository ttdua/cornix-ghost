import Compression
import Foundation
import Testing
@testable import CornixGhost

@Suite struct VialClientTests {
    /// `[layer][row][col]` rebuilt straight from the fixture bytes, independent of `VialLayout.decode`.
    private func fixtureKeymapByHand(rows: Int, cols: Int) throws -> [[[UInt16]]] {
        let bytes = [UInt8](try Fixtures.keymap())
        let perLayer = rows * cols * 2
        return (0..<bytes.count / perLayer).map { layer in
            (0..<rows).map { row in
                (0..<cols).map { col in
                    let index = layer * perLayer + (row * cols + col) * 2
                    return UInt16(bytes[index]) << 8 | UInt16(bytes[index + 1])
                }
            }
        }
    }

    @Test func identifyParsesUID() async throws {
        let device = try FakeVialDevice.cornix()
        #expect(try await VialClient(device: device).identify() == "ea4c379db209bcb9")
        #expect(device.sent == [VialProtocol.keyboardIDCommand()])
    }

    @Test func fixtureKeymap() async throws {
        let layout = try await VialClient(device: try FakeVialDevice.cornix()).readLayout(uid: Fixtures.uid)
        #expect(layout.uid == Fixtures.uid)
        #expect(layout.rows == 8)
        #expect(layout.cols == 7)
        #expect(layout.layerCount == 10)
        #expect(layout.keymap == (try fixtureKeymapByHand(rows: 8, cols: 7)))
        #expect(layout.keymap[0][0][1] == 0x0014)
        #expect(layout.keymap[0][3][4] == 0x5221)
        #expect(layout == (try VialLayout.decode(definition: try Fixtures.definition(), keymap: try Fixtures.keymap(), uid: Fixtures.uid)))
    }

    @Test func onlyReadCommands() async throws {
        let device = try FakeVialDevice.cornix()
        let client = VialClient(device: device)
        _ = try await client.readLayout(uid: try await client.identify())
        let sent = device.sent
        // 1 ID + 1 size + ceil(760 / 32) blocks + 1 layer count + ceil(1120 / 28) chunks.
        let expectedCount: Int = 1 + 1 + 24 + 1 + 40
        #expect(sent.count == expectedCount)
        for report in sent {
            #expect(report.count == 32)
            let allowed = report[0] == 0x11 || report[0] == 0x12 || (report[0] == 0xFE && report[1] <= 0x02)
            #expect(allowed, "unexpected command \(report.prefix(2))")
        }
    }

    @Test func failedChunkNoPartial() async throws {
        // Requests: 0 size, 1...24 blocks, 25 layer count, 26... keymap chunks; fail the fourth chunk.
        let device = try FakeVialDevice.cornix(fault: .silent(at: 29))
        let client = VialClient(device: device, timeout: .milliseconds(50))
        await #expect(throws: VialTransportError.timeout) {
            _ = try await client.readLayout(uid: Fixtures.uid)
        }
        #expect(device.sent.count == 30, "no request after the failed chunk")
    }

    @Test func unplugFailsPending() async throws {
        let device = try FakeVialDevice.cornix(fault: .unplug(at: 5))
        await #expect(throws: VialTransportError.unplugged) {
            _ = try await VialClient(device: device).readLayout(uid: Fixtures.uid)
        }
    }

    @Test func oversizedDefinitionRejected() async throws {
        let device = FakeVialDevice(definitionXZ: Data(count: (1 << 20) + 1), keymap: Data(), layers: 1)
        await #expect(throws: VialClient.Failure.definitionTooLarge) {
            _ = try await VialClient(device: device).readLayout(uid: Fixtures.uid)
        }
        #expect(device.sent.count == 1, "no block read after an oversized size")
    }

    @Test func keymapSizeOverflowSafe() throws {
        #expect(try VialClient.keymapSize(layers: 10, rows: 8, cols: 7) == 1120)
        #expect(throws: VialProtocol.Failure.outOfRange) { try VialClient.keymapSize(layers: 255, rows: 255, cols: 255) }
        #expect(throws: VialProtocol.Failure.outOfRange) { try VialClient.keymapSize(layers: 2, rows: Int.max, cols: Int.max) }
    }

    @Test func hugeRowsRejected() async throws {
        let json = #"{"matrix":{"rows":100000,"cols":7},"layouts":{"keymap":[["0,0"]]}}"#
        let xz = try xzCompressed(Data(json.utf8))
        let device = FakeVialDevice(definitionXZ: xz, keymap: Data(), layers: 10)
        await #expect(throws: VialProtocol.Failure.badDefinition) {
            _ = try await VialClient(device: device).readLayout(uid: Fixtures.uid)
        }
        #expect(!device.sent.contains { $0[0] == 0x12 }, "no keymap read for a rejected matrix")
    }

    /// Compresses to an xz stream (`COMPRESSION_LZMA`), the format the keyboard serves.
    private func xzCompressed(_ data: Data) throws -> Data {
        let input = [UInt8](data)
        var output = [UInt8](repeating: 0, count: input.count + 1024)
        let count = compression_encode_buffer(&output, output.count, input, input.count, nil, COMPRESSION_LZMA)
        try #require(count > 0)
        return Data(output.prefix(count))
    }

    @Test func zeroLayersRejected() async throws {
        let xz = try Data(contentsOf: Fixtures.directory.appendingPathComponent("cornix-vial-definition.xz"))
        let device = FakeVialDevice(definitionXZ: xz, keymap: Data(), layers: 0)
        await #expect(throws: VialClient.Failure.badLayerCount) {
            _ = try await VialClient(device: device).readLayout(uid: Fixtures.uid)
        }
    }
}
