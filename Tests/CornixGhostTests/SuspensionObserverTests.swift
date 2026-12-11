import AppKit
import Foundation
import Testing
@testable import CornixGhost

@MainActor
@Suite struct SuspensionObserverTests {
    private final class Reasons { var calls: [String] = [] }

    private let workspace = NotificationCenter()
    private let distributed = NotificationCenter()

    private func make() -> (SuspensionObserver, Reasons, Settings, GhostModel) {
        let name = "SuspensionObserverTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let settings = Settings(defaults: defaults)
        let model = GhostModel(settings: settings)
        model.connection = .usb
        let reasons = Reasons()
        let observer = SuspensionObserver(settings: settings, model: model, workspaceCenter: workspace,
                                          distributedCenter: distributed) { reasons.calls.append("\($0) \($1)") }
        return (observer, reasons, settings, model)
    }

    @Test func hiddenFollowsEffectiveVisibilityNotPeek() {
        let (observer, reasons, settings, model) = make()
        settings.ghostVisible = false
        model.isPeeking = true
        settings.ghostVisible = true
        settings.hideWhenUnplugged = true
        model.connection = .notConnected
        model.connection = .pausedManually
        #expect(reasons.calls == ["hidden false", "hidden true", "hidden false", "hidden true", "hidden false"])
        withExtendedLifetime(observer) {}
    }

    @Test func sleepAndScreenLockFromNotifications() {
        let (observer, reasons, _, _) = make()
        workspace.post(name: NSWorkspace.willSleepNotification, object: nil)
        workspace.post(name: NSWorkspace.willSleepNotification, object: nil)
        distributed.post(name: SuspensionObserver.screenLocked, object: nil)
        workspace.post(name: NSWorkspace.didWakeNotification, object: nil)
        distributed.post(name: SuspensionObserver.screenUnlocked, object: nil)
        #expect(reasons.calls == ["hidden false", "sleeping true", "screenLocked true", "sleeping false", "screenLocked false"])
        withExtendedLifetime(observer) {}
    }
}
