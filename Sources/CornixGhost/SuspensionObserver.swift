import AppKit
import Combine

/// Turns system and overlay state into polling suspension reasons, from notifications only (no timers):
/// hidden = the ghost is effectively hidden (Show Ghost off, or Hide When Unplugged while unplugged; a peek does
/// not count), sleeping = between `willSleep` and `didWake`, screenLocked = between the screen lock and unlock
/// distributed notifications. Each change is reported once.
@MainActor
final class SuspensionObserver {
    static let screenLocked = Notification.Name("com.apple.screenIsLocked")
    static let screenUnlocked = Notification.Name("com.apple.screenIsUnlocked")

    private var bag = Set<AnyCancellable>()

    init(settings: Settings, model: GhostModel,
         workspaceCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
         distributedCenter: NotificationCenter = DistributedNotificationCenter.default(),
         setSuspended: @escaping (SuspendReason, Bool) -> Void) {
        Publishers.CombineLatest3(settings.$ghostVisible, settings.$hideWhenUnplugged, model.$connection)
            .map { !GhostVisibility.effective(ghostVisible: $0, hideWhenUnplugged: $1, connection: $2) }
            .removeDuplicates()
            .sink { setSuspended(.hidden, $0) }
            .store(in: &bag)
        observe(workspaceCenter, NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification) {
            setSuspended(.sleeping, $0)
        }
        observe(distributedCenter, Self.screenLocked, Self.screenUnlocked) { setSuspended(.screenLocked, $0) }
    }

    /// `on` notifications set the reason, `off` ones clear it; repeats of the same value are dropped.
    private func observe(_ center: NotificationCenter, _ on: Notification.Name, _ off: Notification.Name,
                         _ report: @escaping (Bool) -> Void) {
        center.publisher(for: on).map { _ in true }
            .merge(with: center.publisher(for: off).map { _ in false })
            .removeDuplicates()
            .sink(receiveValue: report)
            .store(in: &bag)
    }
}
