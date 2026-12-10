import AppKit

// Based on Voyager Ghost by Tomas Bulva (MIT).

// Command-line helper (used for debugging):
//   CornixGhost --render-icon <output-dir>
if let i = CommandLine.arguments.firstIndex(of: "--render-icon") {
    let dir = URL(fileURLWithPath: CommandLine.arguments.indices.contains(i + 1) ? CommandLine.arguments[i + 1] : "build/icon")
    _ = NSApplication.shared
    do {
        try MainActor.assumeIsolated { try IconRenderer.render(to: dir) }
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("icon render failed: \(error)\n".utf8))
        exit(1)
    }
}

let app = NSApplication.shared
let appDelegate = AppDelegate()
app.delegate = appDelegate
app.run()
