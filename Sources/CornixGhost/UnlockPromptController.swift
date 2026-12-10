import AppKit
import Combine
import SwiftUI

/// "Hold A + S", the countdown the keyboard reports and Cancel. Redrawn only when the keyboard reports a new value.
struct UnlockPromptView: View {
    @ObservedObject var state: UnlockPromptState
    /// The cached layout, read when the keys change; the prompt does not observe the ghost.
    let layout: () -> VialLayout?
    let cancel: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(UnlockPrompt.text(keys: state.keys, layout: layout()))
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center)
            Text(state.remaining.map { "Keep holding… \($0)" } ?? "Keep holding the keys")
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
            Button("Cancel", action: cancel)
                .keyboardShortcut(.cancelAction)
        }
        .padding(24)
        .frame(minWidth: 280)
    }
}

/// The unlock keys are typed into the active app while the user holds them (Vial does not swallow them),
/// so the panel takes them: no beep, Esc cancels, everything else is ignored.
final class UnlockPromptPanel: NSPanel {
    var onCancel: () -> Void = {}

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { onCancel() }
    }
}

/// The unlock prompt panel: shown while the unlock flow runs, closed otherwise. No timer: it follows `state`.
final class UnlockPromptController: NSObject, NSWindowDelegate {
    private let state: UnlockPromptState
    private let layout: () -> VialLayout?
    private let cancel: () -> Void
    private var panel: UnlockPromptPanel?
    /// The app that was active before the prompt, given the focus back when it closes.
    private var previousApp: NSRunningApplication?
    private var bag = Set<AnyCancellable>()

    init(state: UnlockPromptState, layout: @escaping () -> VialLayout?, cancel: @escaping () -> Void) {
        self.state = state
        self.layout = layout
        self.cancel = cancel
        super.init()
        state.$isUnlocking
            .removeDuplicates()
            .sink { [weak self] unlocking in if unlocking { self?.show() } else { self?.hide() } }
            .store(in: &bag)
    }

    private func show() {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        previousApp = NSWorkspace.shared.frontmostApplication.flatMap {
            $0.processIdentifier == ProcessInfo.processInfo.processIdentifier ? nil : $0
        }
        panel.center()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    /// Ordered out rather than closed, so closing by hand stays the only path that cancels.
    private func hide() {
        panel?.orderOut(nil)
        previousApp?.activate()
        previousApp = nil
    }

    private func makePanel() -> UnlockPromptPanel {
        let view = UnlockPromptView(state: state, layout: layout, cancel: cancel)
        let panel = UnlockPromptPanel(contentViewController: NSHostingController(rootView: view))
        panel.onCancel = cancel
        panel.title = "Unlock Live Keys"
        panel.styleMask = [.titled, .closable]
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        return panel
    }

    /// The close button acts like Cancel; the flow's `.cached` then hides the panel.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        cancel()
        return false
    }
}
