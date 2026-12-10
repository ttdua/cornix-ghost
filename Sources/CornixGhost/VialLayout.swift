import Foundation

enum VialLayoutError: Error, Equatable {
    /// The definition JSON lacks the matrix, the KLE keymap, or any key.
    case badDefinition
    /// The keymap buffer is empty or not a whole number of layers.
    case badBuffer
}

struct CustomKeycode: Codable, Equatable {
    let name: String
    let title: String
    let shortName: String
}

/// A Vial keyboard layout: raw keycodes per layer plus the KLE geometry, ready to cache.
struct VialLayout: Codable, Equatable {
    let uid: String
    let name: String
    let firmware: String
    let rows: Int
    let cols: Int
    /// Raw QMK keycodes indexed `[layer][row][col]`.
    let keymap: [[[UInt16]]]
    let customKeycodes: [CustomKeycode]
    /// KLE keymap array as JSON, kept verbatim so the cache round-trips without loss.
    let kle: Data

    var layerCount: Int { keymap.count }

    /// Builds a layout from a Vial definition JSON and a raw keymap buffer (big-endian `UInt16`, layer-major).
    static func decode(definition: Data, keymap buffer: Data, uid: String) throws -> VialLayout {
        let header: Header
        let kle: Data
        do {
            header = try JSONDecoder().decode(Header.self, from: definition)
            kle = try kleKeymapJSON(definition)
        } catch {
            throw VialLayoutError.badDefinition
        }
        let rows = header.matrix.rows
        let cols = header.matrix.cols
        guard rows > 0, cols > 0, let keys = try? KLEGeometry.keys(fromKLE: kle), !keys.isEmpty else {
            throw VialLayoutError.badDefinition
        }
        return VialLayout(
            uid: uid,
            name: header.name ?? "",
            firmware: header.firmware ?? "",
            rows: rows,
            cols: cols,
            keymap: try decodeKeymap(buffer, rows: rows, cols: cols),
            customKeycodes: header.customKeycodes ?? [],
            kle: kle
        )
    }

    private struct Header: Decodable {
        struct Matrix: Decodable {
            let rows: Int
            let cols: Int
        }

        struct Layouts: Decodable {
            let labels: [[String]]?
        }

        let name: String?
        let matrix: Matrix
        let customKeycodes: [CustomKeycode]?
        let layouts: Layouts?

        /// Firmware label is `layouts.labels[0][1]`.
        var firmware: String? {
            guard let pair = layouts?.labels?.first, pair.count > 1 else { return nil }
            return pair[1]
        }
    }

    private static func kleKeymapJSON(_ definition: Data) throws -> Data {
        let root = try JSONSerialization.jsonObject(with: definition) as? [String: Any]
        let layouts = root?["layouts"] as? [String: Any]
        guard let keymap = layouts?["keymap"] as? [Any] else { throw VialLayoutError.badDefinition }
        return try JSONSerialization.data(withJSONObject: keymap)
    }

    private static func decodeKeymap(_ buffer: Data, rows: Int, cols: Int) throws -> [[[UInt16]]] {
        let bytes = [UInt8](buffer)
        let keysPerLayer = rows * cols
        guard !bytes.isEmpty, bytes.count % (keysPerLayer * 2) == 0 else { throw VialLayoutError.badBuffer }
        let codes: [UInt16] = stride(from: 0, to: bytes.count, by: 2).map { index in
            (UInt16(bytes[index]) << 8) | UInt16(bytes[index + 1])
        }
        return stride(from: 0, to: codes.count, by: keysPerLayer).map { layerStart in
            (0..<rows).map { row in
                let start = layerStart + row * cols
                return Array(codes[start..<start + cols])
            }
        }
    }
}
