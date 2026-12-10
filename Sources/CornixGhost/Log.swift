import Foundation

/// Tiny stderr logger. Run with `VG_DEBUG=1` to see HID traffic and layout loading.
enum Log {
    static let enabled = ProcessInfo.processInfo.environment["VG_DEBUG"] != nil

    private static let clock: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    static func debug(_ message: @autoclosure () -> String) {
        guard enabled else { return }
        let line = "[\(clock.string(from: Date()))] \(message())\n"
        FileHandle.standardError.write(Data(line.utf8))
    }
}
