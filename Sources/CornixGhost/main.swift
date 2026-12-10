import AppKit

// Command-line helpers (used for debugging and for rendering the README media):
//   CornixGhost --keymapp status|disconnect|connect
//   CornixGhost --render-docs <output-dir>
//   CornixGhost --render-icon <output-dir>
//   CornixGhost --render-dmg-background <output-dir>
let arguments = CommandLine.arguments
if let i = arguments.firstIndex(of: "--keymapp") {
    let command = arguments.indices.contains(i + 1) ? arguments[i + 1] : "status"
    do {
        switch command {
        case "disconnect": print("disconnect:", try KeymappAPI.disconnectKeyboard())
        case "connect": print("connect:", try KeymappAPI.connectAnyKeyboard())
        default: print(try KeymappAPI.status())
        }
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
}

if let i = arguments.firstIndex(of: "--render-icon") {
    let dir = URL(fileURLWithPath: arguments.indices.contains(i + 1) ? arguments[i + 1] : "build/icon")
    _ = NSApplication.shared
    do {
        try MainActor.assumeIsolated { try IconRenderer.render(to: dir) }
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("icon render failed: \(error)\n".utf8))
        exit(1)
    }
}

if let i = arguments.firstIndex(of: "--render-dmg-background") {
    let dir = URL(fileURLWithPath: arguments.indices.contains(i + 1) ? arguments[i + 1] : "packaging/macos/dmg")
    _ = NSApplication.shared
    do {
        try MainActor.assumeIsolated { try IconRenderer.renderDiskImageBackground(to: dir) }
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("disk image background render failed: \(error)\n".utf8))
        exit(1)
    }
}

if let i = arguments.firstIndex(of: "--render-docs") {
    let dir = URL(fileURLWithPath: arguments.indices.contains(i + 1) ? arguments[i + 1] : "docs/media")
    let layout = arguments.firstIndex(of: "--layout").flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
        ?? "voyager:Pm0KL/or7RDr"
    let video = !arguments.contains("--no-video")
    _ = NSApplication.shared // fonts, SF Symbols
    Task { @MainActor in
        do {
            try await DocsRenderer.run(outputDirectory: dir, layoutInput: layout, video: video)
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("render failed: \(error)\n".utf8))
            exit(1)
        }
    }
    RunLoop.main.run()
}

let app = NSApplication.shared
let appDelegate = AppDelegate()
app.delegate = appDelegate
app.run()
