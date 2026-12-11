import Foundation

/// Reads a Vial keyboard's identity and layout over a `VialDevice`.
/// Sends read commands (`FE 00`, `FE 01`, `FE 02`, `11`, `12`), the unlock handshake (`FE 05`-`FE 07`), lock (`FE 08`)
/// and matrix reads (`02 03`); never writes the keymap. Any failed step throws, no partial layout.
struct VialClient: Sendable {
    enum Failure: Error, Equatable {
        case definitionTooLarge
        case badLayerCount
        case badKeymapReply
    }

    /// Same cap as the decompressed definition; the compressed one is far smaller.
    static let maxDefinitionSize = 1 << 20
    /// Keymap offsets are 16-bit in the `12` command.
    private static let maxKeymapSize = 0x10000

    let device: VialDevice
    let timeout: Duration

    init(device: VialDevice, timeout: Duration = .milliseconds(500)) {
        self.device = device
        self.timeout = timeout
    }

    /// Returns the keyboard's Vial UID as lowercase hex.
    func identify() async throws -> String {
        try VialProtocol.parseKeyboardID(try await exchange(VialProtocol.keyboardIDCommand())).uid
    }

    func readLayout(uid: String) async throws -> VialLayout {
        let definition = try await readDefinition()
        let (rows, cols) = try VialProtocol.matrixSize(definition: definition)
        let layers = try VialProtocol.parseLayerCount(try await exchange(VialProtocol.layerCountCommand()))
        guard layers > 0 else { throw Failure.badLayerCount }
        let keymap = try await readKeymap(size: try Self.keymapSize(layers: layers, rows: rows, cols: cols))
        return try VialLayout.decode(definition: definition, keymap: keymap, uid: uid)
    }

    // MARK: Live keys

    func unlockStatus() async throws -> VialProtocol.UnlockStatus {
        try VialProtocol.parseUnlockStatus(try await exchange(VialProtocol.unlockStatusCommand()))
    }

    /// Starts the unlock countdown; the keyboard replies with no useful payload.
    func startUnlock() async throws {
        _ = try await exchange(VialProtocol.unlockStartCommand())
    }

    func pollUnlock() async throws -> VialProtocol.UnlockPoll {
        try VialProtocol.parseUnlockPoll(try await exchange(VialProtocol.unlockPollCommand()))
    }

    func lock() async throws {
        _ = try await exchange(VialProtocol.lockCommand())
    }

    func matrixState(rows: Int, cols: Int) async throws -> Set<MatrixPosition> {
        try VialProtocol.decodeMatrix(try await exchange(VialProtocol.matrixCommand()), rows: rows, cols: cols)
    }

    private func readDefinition() async throws -> Data {
        let size = try VialProtocol.parseDefinitionSize(try await exchange(VialProtocol.definitionSizeCommand()))
        guard size > 0 else { throw VialProtocol.Failure.badDefinition }
        guard size <= Self.maxDefinitionSize else { throw Failure.definitionTooLarge }
        var blocks: [[UInt8]] = []
        var received = 0
        var index: UInt32 = 0
        while received < size {
            let block = try await exchange(VialProtocol.definitionBlockCommand(index))
            guard block.count == VialProtocol.reportSize else { throw VialProtocol.Failure.shortReply }
            blocks.append(block)
            received += block.count
            index += 1
        }
        let compressed = VialProtocol.assembleDefinition(blocks: blocks, size: size)
        guard compressed.count == size else { throw VialProtocol.Failure.badDefinition }
        return try VialProtocol.decompress(compressed)
    }

    /// `layers × rows × cols × 2`, rejecting overflow and sizes beyond the 16-bit offset range.
    static func keymapSize(layers: Int, rows: Int, cols: Int) throws -> Int {
        var size = 2
        for factor in [layers, rows, cols] {
            let (product, overflow) = size.multipliedReportingOverflow(by: factor)
            guard !overflow, product <= maxKeymapSize else { throw VialProtocol.Failure.outOfRange }
            size = product
        }
        return size
    }

    private func readKeymap(size: Int) async throws -> Data {
        var keymap = Data(capacity: size)
        for chunk in VialProtocol.chunks(total: size, size: VialProtocol.keymapChunk) {
            let command = try VialProtocol.keymapReadCommand(offset: chunk.offset, length: chunk.length)
            let reply = try await exchange(command)
            // Reply echoes `12 hi lo n`, then the data.
            guard reply.count >= 4 + chunk.length, VialProtocol.echoesKeymapRead(reply, command: command) else {
                throw Failure.badKeymapReply
            }
            keymap.append(contentsOf: reply[4..<4 + chunk.length])
        }
        return keymap
    }

    private func exchange(_ command: [UInt8]) async throws -> [UInt8] {
        try await device.exchange(command, timeout: timeout)
    }
}
