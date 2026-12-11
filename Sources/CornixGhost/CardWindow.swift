import AppKit
import SwiftUI

/// Borderless card: no title bar, a blurred transparent background with rounded corners, closes on Esc.
final class CardWindow: NSPanel {
    static let cornerRadius: CGFloat = 18

    init(size: NSSize, content: NSView) {
        super.init(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        // Above the overlay, which sits at the status bar level.
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovableByWindowBackground = true
        animationBehavior = .none
        contentView = Self.blurred(content)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) { close() }

    private static func blurred(_ content: NSView) -> NSView {
        let blur = NSVisualEffectView()
        blur.material = .hudWindow
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.wantsLayer = true
        blur.layer?.cornerRadius = cornerRadius
        blur.layer?.cornerCurve = .continuous
        blur.layer?.masksToBounds = true
        content.translatesAutoresizingMaskIntoConstraints = false
        blur.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: blur.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: blur.trailingAnchor),
            content.topAnchor.constraint(equalTo: blur.topAnchor),
            content.bottomAnchor.constraint(equalTo: blur.bottomAnchor),
        ])
        return blur
    }
}

/// Owns one card window; shows it in front and reports when it closes, whichever way.
@MainActor
final class CardController: NSObject, NSWindowDelegate {
    private let size: NSSize
    private let content: () -> AnyView
    private let onClose: () -> Void
    /// Nil while the card is closed; each show builds a fresh window, so no view state outlives a close.
    private(set) var window: CardWindow?

    init(size: NSSize, onClose: @escaping () -> Void = {}, content: @escaping () -> AnyView) {
        self.size = size
        self.content = content
        self.onClose = onClose
    }

    func show() {
        if window == nil {
            let card = CardWindow(size: size, content: NSHostingView(rootView: content()))
            card.delegate = self
            card.center()
            window = card
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func close() { window?.close() }

    nonisolated func windowWillClose(_ notification: Notification) {
        MainActor.assumeIsolated {
            window?.delegate = nil
            window = nil
            onClose()
        }
    }
}
