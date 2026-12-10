import XCTest
@testable import CornixGhost

/// The reader of Keymapp's protobuf replies.
final class ProtoReaderTests: XCTestCase {
    private func describe(_ bytes: [UInt8]) -> [String] {
        ProtoReader.fields(Data(bytes)).map { field in
            switch field.value {
            case .varint(let v): return "\(field.number)=varint \(v)"
            case .bytes(let d): return "\(field.number)=bytes \(String(decoding: d, as: UTF8.self))"
            case .fixed(let v): return "\(field.number)=fixed \(v)"
            }
        }
    }

    func testEveryWireType() {
        let message: [UInt8] = [
            0x08, 0x96, 0x01,                                      // 1: varint 150
            0x12, 0x02, 0x68, 0x69,                                // 2: "hi"
            0x1D, 0x01, 0x00, 0x00, 0x00,                          // 3: 32 bit, little endian
            0x21, 0x02, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,  // 4: 64 bit, little endian
            0x80, 0x01, 0x01,                                      // 16: a field number of two bytes
        ]
        XCTAssertEqual(describe(message), ["1=varint 150", "2=bytes hi", "3=fixed 1", "4=fixed 258", "16=varint 1"])
    }

    func testEmptyAndEmptyBytes() {
        XCTAssertEqual(describe([]), [])
        XCTAssertEqual(describe([0x0A, 0x00]), ["1=bytes "])
    }

    func testACutOffReplyKeepsWhatWasWhole() {
        XCTAssertEqual(describe([0x08, 0x01, 0x12, 0x05, 0x68]), ["1=varint 1"], "bytes shorter than their length")
        XCTAssertEqual(describe([0x08, 0x01, 0x1D, 0x01, 0x00]), ["1=varint 1"], "half a 32 bit value")
        XCTAssertEqual(describe([0x08, 0x01, 0x21, 0x01]), ["1=varint 1"], "part of a 64 bit value")
        XCTAssertEqual(describe([0x08, 0x01, 0x10, 0x80]), ["1=varint 1"], "a varint without its end")
    }

    func testJunkStopsTheReader() {
        XCTAssertEqual(describe([0x08, 0x01, 0x0B, 0x08, 0x02]), ["1=varint 1"], "wire type 3 is not read")
        XCTAssertEqual(describe([UInt8](repeating: 0xFF, count: 12)), [], "a varint longer than 64 bits")
    }
}
