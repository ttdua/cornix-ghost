import AppKit

/// Tells whether Ergohaven's Entropy app runs; the session must not touch the keyboard while it does.
protocol EntropyWatcher: AnyObject {
    var isRunning: Bool { get }
    /// Called with the new running state when it changes, on an arbitrary thread; handlers must not block.
    var onChange: ((Bool) -> Void)? { get set }
}

final class WorkspaceEntropyWatcher: EntropyWatcher {
    static let bundleID = "com.ergohaven.entropy"

    private let lock = NSLock()
    private let queue = OperationQueue()
    private var handler: ((Bool) -> Void)?
    private var last: Bool
    private var tokens: [NSObjectProtocol] = []

    init() {
        queue.maxConcurrentOperationCount = 1
        last = Self.running(excluding: nil)
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            tokens.append(center.addObserver(forName: name, object: nil, queue: queue) { [weak self] note in
                self?.apply(note)
            })
        }
    }

    deinit {
        tokens.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
    }

    var isRunning: Bool { Self.running(excluding: nil) }

    var onChange: ((Bool) -> Void)? {
        get { lock.withLock { handler } }
        set { lock.withLock { handler = newValue } }
    }

    private func apply(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.bundleIdentifier == Self.bundleID else { return }
        let terminated = note.name == NSWorkspace.didTerminateApplicationNotification
        let now = Self.running(excluding: terminated ? app.processIdentifier : nil)
        let callback: ((Bool) -> Void)? = lock.withLock {
            guard now != last else { return nil }
            last = now
            return handler
        }
        callback?(now)
    }

    private static func running(excluding pid: pid_t?) -> Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains { $0.processIdentifier != pid }
    }
}
