import AppKit

/// Tells whether the pointer is over the overlay, from global mouse-moved events: no timers, no
/// polling, no Accessibility permission. Publishes only when inside/outside flips.
/// Known limits: the state is stale until the next move after the overlay appears or editing
/// ends; global monitors do not fire over the app's own windows.
@MainActor
final class HoverMonitor {
    private let frame: () -> CGRect
    private let pointer: () -> CGPoint
    private let install: (@escaping () -> Void) -> Any?
    private let remove: (Any) -> Void
    private let onChange: (Bool) -> Void
    private var token: Any?
    private var inside = false

    init(frame: @escaping () -> CGRect,
         pointer: @escaping () -> CGPoint = { NSEvent.mouseLocation },
         install: @escaping (@escaping () -> Void) -> Any? = HoverMonitor.installGlobal,
         remove: @escaping (Any) -> Void = { NSEvent.removeMonitor($0) },
         onChange: @escaping (Bool) -> Void) {
        self.frame = frame
        self.pointer = pointer
        self.install = install
        self.remove = remove
        self.onChange = onChange
    }

    nonisolated static func installGlobal(_ handler: @escaping () -> Void) -> Any? {
        NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { _ in
            DispatchQueue.main.async(execute: handler)
        }
    }

    func start() {
        guard token == nil else { return }
        token = install { [weak self] in
            MainActor.assumeIsolated { self?.handleMove() }
        }
    }

    func stop() {
        if let token {
            remove(token)
            self.token = nil
        }
        publish(false)
    }

    func handleMove() {
        publish(frame().contains(pointer()))
    }

    private func publish(_ now: Bool) {
        guard now != inside else { return }
        inside = now
        onChange(now)
    }
}
