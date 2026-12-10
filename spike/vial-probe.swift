// THROWAWAY SPIKE: probe a Vial keyboard (Cornix) over raw HID on macOS.
// Checks: device discovery (USB/BT), Vial ID + definition, keymap read,
// unlock status/flow, and matrix polling.
//
//   swiftc -O -o /tmp/vial-probe spike/vial-probe.swift && /tmp/vial-probe [seconds] [--unlock]
import Compression
import Foundation
import IOKit.hid

setvbuf(stdout, nil, _IOLBF, 0) // line-buffered so prompts show up live through `| tee`
let args = CommandLine.arguments.dropFirst()
let pollSeconds = Double(args.first { Double($0) != nil } ?? "10") ?? 10
let wantUnlock = args.contains("--unlock")

func hex(_ r: IOReturn) -> String { String(format: "0x%08x", UInt32(bitPattern: r)) }
func hx(_ b: some Sequence<UInt8>) -> String { b.map { String(format: "%02x", $0) }.joined(separator: " ") }

let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
IOHIDManagerSetDeviceMatching(mgr, [kIOHIDPrimaryUsagePageKey: 0xFF60, kIOHIDPrimaryUsageKey: 0x61] as CFDictionary)
IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetCurrent(), CFRunLoopMode.defaultMode.rawValue)
print("manager open:", hex(IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))))

let devices = (IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice>) ?? []
print("raw HID (0xFF60/0x61) devices:", devices.count)
func prop(_ d: IOHIDDevice, _ k: String) -> Any { IOHIDDeviceGetProperty(d, k as CFString) ?? "nil" }
for d in devices {
    print(" -", prop(d, kIOHIDProductKey), "vid", prop(d, kIOHIDVendorIDKey), "pid", prop(d, kIOHIDProductIDKey),
          "transport", prop(d, kIOHIDTransportKey), "in", prop(d, kIOHIDMaxInputReportSizeKey),
          "out", prop(d, kIOHIDMaxOutputReportSizeKey))
}
guard let dev = devices.first(where: { "\(prop($0, kIOHIDProductKey))".localizedCaseInsensitiveContains("cornix") })
    ?? devices.first else { print("no device"); exit(1) }
print("using:", prop(dev, kIOHIDProductKey), "/", prop(dev, kIOHIDTransportKey))
print("device open:", hex(IOHIDDeviceOpen(dev, IOOptionBits(kIOHIDOptionsTypeNone))))

var lastReport: [UInt8]?
let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
IOHIDDeviceRegisterInputReportCallback(dev, buf, 64, { _, _, _, _, _, report, len in
    lastReport = Array(UnsafeBufferPointer(start: report, count: len))
}, nil)

/// Send one 32-byte report and wait for the reply (Vial is strictly request/response).
func exchange(_ cmd: [UInt8], timeout: Double = 0.5) -> [UInt8]? {
    var p = [UInt8](repeating: 0, count: 32)
    for (i, b) in cmd.enumerated() { p[i] = b }
    lastReport = nil
    let r = IOHIDDeviceSetReport(dev, kIOHIDReportTypeOutput, 0, p, p.count)
    if r != kIOReturnSuccess { print("  OUT", hx(cmd), "->", hex(r)); return nil }
    let deadline = Date().addingTimeInterval(timeout)
    while lastReport == nil && Date() < deadline { CFRunLoopRunInMode(.defaultMode, 0.002, true) }
    return lastReport
}
func le32(_ b: ArraySlice<UInt8>) -> Int { b.prefix(4).enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) } }

// VIA protocol version
if let r = exchange([0x01]) { print("VIA protocol:", Int(r[1]) << 8 | Int(r[2])) }

// Vial keyboard id
guard let id = exchange([0xFE, 0x00]) else { print("no reply to Vial GET_KEYBOARD_ID"); exit(2) }
print("Vial protocol:", le32(id[0...]), "uid:", hx(id[4..<12].reversed()))

// Definition (xz-compressed JSON)
guard let sz = exchange([0xFE, 0x01]) else { exit(3) }
let defSize = le32(sz[0...])
var compressed: [UInt8] = []
var block: UInt32 = 0
let t0 = Date()
while compressed.count < defSize {
    let b = withUnsafeBytes(of: block.littleEndian, Array.init)
    guard let r = exchange([0xFE, 0x02] + b) else { print("definition read failed at block", block); exit(4) }
    compressed += r.prefix(min(32, defSize - compressed.count))
    block += 1
}
try? Data(compressed).write(to: URL(fileURLWithPath: "/tmp/cornix-vial-definition.xz"))
print("definition: \(defSize) bytes compressed in \(String(format: "%.2f", Date().timeIntervalSince(t0)))s")

func xzDecode(_ input: [UInt8]) -> Data? {
    let cap = 1 << 20
    let out = UnsafeMutablePointer<UInt8>.allocate(capacity: cap)
    defer { out.deallocate() }
    let n = compression_decode_buffer(out, cap, input, input.count, nil, COMPRESSION_LZMA)
    return n > 0 ? Data(bytes: out, count: n) : nil
}
guard let json = xzDecode(compressed),
      let def = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
      let matrix = def["matrix"] as? [String: Int], let rows = matrix["rows"], let cols = matrix["cols"]
else { print("definition decode failed"); exit(5) }
print("definition JSON \(json.count) bytes, name:", def["name"] ?? "?", "matrix \(rows)x\(cols)")
try? json.write(to: URL(fileURLWithPath: "/tmp/cornix-vial-definition.json"))

// Keymap
let layers = Int(exchange([0x11])?[1] ?? 0)
let keymapSize = layers * rows * cols * 2
var keymap: [UInt8] = []
let t1 = Date()
for off in stride(from: 0, to: keymapSize, by: 28) {
    let n = min(28, keymapSize - off)
    guard let r = exchange([0x12, UInt8(off >> 8), UInt8(off & 0xFF), UInt8(n)]) else { print("keymap read failed"); exit(6) }
    keymap += r[4..<4 + n]
}
print("layers: \(layers), keymap \(keymap.count) bytes in \(String(format: "%.2f", Date().timeIntervalSince(t1)))s")
for l in 0..<layers {
    let codes = (0..<rows * cols).map { i -> UInt16 in
        let o = (l * rows * cols + i) * 2; return UInt16(keymap[o]) << 8 | UInt16(keymap[o + 1])
    }
    print(" L\(l):", codes.map { String(format: "%04x", $0) }.joined(separator: " "))
}
try? Data(keymap).write(to: URL(fileURLWithPath: "/tmp/cornix-keymap.bin"))

// Unlock status
func unlockStatus() -> (unlocked: Bool, inProgress: Bool, keys: [(Int, Int)])? {
    guard let r = exchange([0xFE, 0x05]) else { return nil }
    let keys = stride(from: 2, to: 30, by: 2).compactMap { i -> (Int, Int)? in
        r[i] == 0xFF || r[i + 1] == 0xFF ? nil : (Int(r[i]), Int(r[i + 1]))
    }
    return (r[0] == 1, r[1] == 1, keys)
}
guard var st = unlockStatus() else { exit(7) }
print("unlock status: unlocked=\(st.unlocked) inProgress=\(st.inProgress) unlockKeys(row,col)=\(st.keys)")

if !st.unlocked && wantUnlock {
    print(">> Hold the unlock keys \(st.keys) now…")
    _ = exchange([0xFE, 0x06])
    while true {
        guard let r = exchange([0xFE, 0x07]) else { break }
        print("  unlock poll: unlocked=\(r[0]) inProgress=\(r[1]) remaining=\(r[2])")
        if r[0] == 1 || r[1] == 0 { break }
        CFRunLoopRunInMode(.defaultMode, 0.1, false)
    }
    st = unlockStatus() ?? st
    print("unlock status now: unlocked=\(st.unlocked)")
}

// Matrix polling
print("polling matrix for \(pollSeconds)s — press some keys…")
let rowBytes = (cols + 7) / 8
var prev = Set<[Int]>()
var polls = 0, failures = 0, totalLatency = 0.0
let end = Date().addingTimeInterval(pollSeconds)
while Date() < end {
    let s = Date()
    guard let r = exchange([0x02, 0x03], timeout: 0.2) else { failures += 1; continue }
    totalLatency += Date().timeIntervalSince(s); polls += 1
    var pressed = Set<[Int]>()
    for row in 0..<rows {
        let rd = r[(2 + row * rowBytes)..<(2 + (row + 1) * rowBytes)]
        for col in 0..<cols where rd[rd.startIndex + rowBytes - 1 - col / 8] & (1 << (col % 8)) != 0 {
            pressed.insert([row, col])
        }
    }
    if pressed != prev { print("  pressed(row,col):", pressed.sorted { $0.lexicographicallyPrecedes($1) }); prev = pressed }
    if polls == 1 { print("  first matrix reply:", hx(r.prefix(2 + rows * rowBytes))) }
}
print(String(format: "polls=%d failures=%d avg latency=%.1fms (~%.0f Hz)", polls, failures,
             polls > 0 ? totalLatency / Double(polls) * 1000 : 0, Double(polls) / pollSeconds))
if wantUnlock { _ = exchange([0xFE, 0x08]); print("locked again") }
