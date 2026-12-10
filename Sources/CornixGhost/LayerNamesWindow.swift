import AppKit
import SwiftUI

/// Pure helper: sets or clears one layer's name. Blank (after trimming) removes the entry.
enum LayerNames {
    static func setting(_ name: String, forLayer index: Int, in names: [String: String]) -> [String: String] {
        var result = names
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        result[String(index)] = trimmed.isEmpty ? nil : trimmed
        return result
    }
}

struct LayerNamesView: View {
    @ObservedObject var settings: Settings
    let layerCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Name your layers. Leave a field empty to show \"Layer n\".")
                .font(.callout)
                .foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 8) {
                ForEach(0..<layerCount, id: \.self) { index in
                    GridRow {
                        Text("Layer \(index)").foregroundStyle(.secondary)
                        TextField("Layer \(index)", text: binding(index))
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 220)
                    }
                }
            }
        }
        .padding(20)
    }

    private func binding(_ index: Int) -> Binding<String> {
        Binding(
            get: { settings.layerNames[String(index)] ?? "" },
            set: { settings.layerNames = LayerNames.setting($0, forLayer: index, in: settings.layerNames) })
    }
}

/// The Layer Names window; same lifecycle as the Shortcuts window.
final class LayerNamesWindowController: NSObject {
    private var window: NSWindow?
    private let settings: Settings
    private let layerCount: () -> Int

    init(settings: Settings, layerCount: @escaping () -> Int) {
        self.settings = settings
        self.layerCount = layerCount
    }

    func show() {
        // Rebuilt each time, so a newly loaded layout's layer count is picked up.
        window?.close()
        let view = LayerNamesView(settings: settings, layerCount: max(layerCount(), 1))
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = "Cornix Ghost Layer Names"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}
