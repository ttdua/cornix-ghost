import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Records the next key press for one action. While it listens, the global shortcuts are switched off,
/// so pressing a shortcut that is already taken records it instead of running it.
final class ShortcutRecorder: ObservableObject {
    @Published private(set) var recording: HotkeyAction?
    @Published var message: String?

    private let settings: Settings
    private let pause: (Bool) -> Void
    private var monitor: Any?

    init(settings: Settings, pause: @escaping (Bool) -> Void) {
        self.settings = settings
        self.pause = pause
    }

    func start(_ action: HotkeyAction) {
        stop()
        recording = action
        message = nil
        pause(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.record(event)
            return nil // swallow it, so the window doesn't beep or type
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if recording != nil { pause(false) }
        recording = nil
    }

    private func record(_ event: NSEvent) {
        guard let action = recording else { return }
        let bare = event.modifierFlags.intersection([.command, .shift, .option, .control]).isEmpty
        if bare && Int(event.keyCode) == kVK_Escape { stop(); return }
        if bare && (Int(event.keyCode) == kVK_Delete || Int(event.keyCode) == kVK_ForwardDelete) {
            settings.shortcuts[action] = nil
            stop()
            return
        }
        guard let shortcut = Shortcut(event: event) else {
            message = "Add a modifier, such as Hyper (⇧⌃⌥⌘) or Meh (⇧⌃⌥). Only F keys work alone."
            return
        }
        // One shortcut, one action: take it away from whatever had it.
        var shortcuts = settings.shortcuts
        if let other = shortcuts.first(where: { $0.value == shortcut && $0.key != action })?.key {
            shortcuts[other] = nil
            message = "\(shortcut.title) moved here from \"\(other.title)\"."
        }
        shortcuts[action] = shortcut
        settings.shortcuts = shortcuts
        stop()
    }
}

struct ShortcutsView: View {
    @ObservedObject var settings: Settings
    @ObservedObject var recorder: ShortcutRecorder
    let failed: () -> Set<HotkeyAction>

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Click a shortcut, then press the keys you want. Esc cancels, ⌫ clears it. Shortcuts on Hyper (⇧⌃⌥⌘) or Meh (⇧⌃⌥) don't clash with other apps; Oryx has HYPR and MEH keys for them.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                ForEach(HotkeyAction.allCases, id: \.self) { action in
                    GridRow {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(action.title).fontWeight(.medium)
                            Text(action.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        .gridColumnAlignment(.leading)
                        recordButton(action)
                        Button {
                            recorder.stop()
                            settings.shortcuts[action] = nil
                        } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.borderless)
                            .foregroundStyle(.secondary)
                            .help("Remove this shortcut")
                            .opacity(settings.shortcuts[action] == nil ? 0 : 1)
                    }
                }
            }

            if let message = recorder.message {
                Text(message).font(.callout).foregroundStyle(.orange)
            }
            let taken = failed().filter { settings.shortcuts[$0] != nil }
            if !taken.isEmpty {
                Text("Another app already uses: " + taken.sorted { $0.hotkeyID < $1.hotkeyID }
                    .compactMap { settings.shortcuts[$0]?.title }.joined(separator: ", ") + ". Pick different keys.")
                    .font(.callout).foregroundStyle(.orange)
            }

            HStack {
                Button("Restore Defaults") {
                    recorder.stop()
                    settings.shortcuts = Settings.defaultShortcuts
                }
                Spacer()
                Button("Put All on Hyper") {
                    recorder.stop()
                    settings.shortcuts = settings.shortcuts.mapValues(\.onHyper)
                }
                .help("Keeps each key and changes its modifiers to Hyper (⇧⌃⌥⌘)")
            }
        }
        .padding(20)
        .frame(width: 520)
    }

    private func recordButton(_ action: HotkeyAction) -> some View {
        let isRecording = recorder.recording == action
        let title = isRecording ? "Press keys…" : (settings.shortcuts[action]?.title ?? "Set Shortcut")
        return Button {
            if isRecording { recorder.stop() } else { recorder.start(action) }
        } label: {
            Text(title)
                .font(.system(.body, design: .rounded).weight(settings.shortcuts[action] == nil && !isRecording ? .regular : .semibold))
                .foregroundStyle(settings.shortcuts[action] == nil && !isRecording ? .secondary : .primary)
                .frame(minWidth: 130)
        }
        .controlSize(.large)
        .tint(isRecording ? .accentColor : nil)
        .buttonStyle(.bordered)
    }
}

/// The Shortcuts window. A menu-bar app has no windows of its own, so it activates itself to take keys.
final class ShortcutsWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let settings: Settings
    private let recorder: ShortcutRecorder
    private let failed: () -> Set<HotkeyAction>

    init(settings: Settings, pause: @escaping (Bool) -> Void, failed: @escaping () -> Set<HotkeyAction>) {
        self.settings = settings
        self.failed = failed
        recorder = ShortcutRecorder(settings: settings, pause: pause)
    }

    func show() {
        if window == nil {
            let view = ShortcutsView(settings: settings, recorder: recorder, failed: failed)
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "Cornix Ghost Shortcuts"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        recorder.stop()
    }
}
