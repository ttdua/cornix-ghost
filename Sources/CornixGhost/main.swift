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

#if DEBUG
// Debug-only seeding of the layout cache from fixture files, e.g. `--import-fixture spike/fixtures`.
if let i = CommandLine.arguments.firstIndex(of: "--import-fixture") {
    guard CommandLine.arguments.indices.contains(i + 1) else {
        FileHandle.standardError.write(Data("import failed: --import-fixture needs a directory\n".utf8))
        exit(1)
    }
    let dir = URL(fileURLWithPath: CommandLine.arguments[i + 1], isDirectory: true)
    switch FixtureImport.run(dir: dir, cache: .standard) {
    case .success:
        exit(0)
    case .failure(let error):
        FileHandle.standardError.write(Data("import failed: \(error.message)\n".utf8))
        exit(1)
    }
}
#endif

let app = NSApplication.shared
let appDelegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = appDelegate
app.run()
