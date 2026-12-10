import Foundation

/// Tiny stderr logger. Run with `CG_DEBUG=1` to see placement and hotkey diagnostics.
enum Log {
    static let enabled = ProcessInfo.processInfo.environment["CG_DEBUG"] != nil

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
