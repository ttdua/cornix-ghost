import CoreGraphics
import Testing
@testable import CornixGhost

@MainActor
struct HoverMonitorTests {
    @MainActor final class Rig {
        var pointer = CGPoint(x: 500, y: 500)
        var installs = 0
        var removed: [Int] = []
        var calls: [Bool] = []
        var handler: (() -> Void)?
        lazy var monitor = HoverMonitor(
            frame: { CGRect(x: 0, y: 0, width: 100, height: 100) },
            pointer: { [unowned self] in self.pointer },
            install: { [unowned self] handler in
                self.installs += 1
                self.handler = handler
                return self.installs
            },
            remove: { [unowned self] token in self.removed.append(token as! Int) },
            onChange: { [unowned self] in self.calls.append($0) })
    }

    @Test func entersPublishesTrue() {
        let rig = Rig()
        rig.monitor.start()
        rig.pointer = CGPoint(x: 50, y: 50)
        rig.monitor.handleMove()
        #expect(rig.calls == [true])
    }

    @Test func secondMoveInsideNoCall() {
        let rig = Rig()
        rig.monitor.start()
        rig.pointer = CGPoint(x: 50, y: 50)
        rig.monitor.handleMove()
        rig.pointer = CGPoint(x: 60, y: 60)
        rig.monitor.handleMove()
        #expect(rig.calls == [true])
    }

    @Test func leavePublishesFalse() {
        let rig = Rig()
        rig.monitor.start()
        rig.pointer = CGPoint(x: 50, y: 50)
        rig.monitor.handleMove()
        rig.pointer = CGPoint(x: 300, y: 50)
        rig.monitor.handleMove()
        #expect(rig.calls == [true, false])
    }

    @Test func stillPointerNoCalls() {
        let rig = Rig()
        rig.monitor.start()
        #expect(rig.calls.isEmpty)
    }

    @Test func startInstallsOnce() {
        let rig = Rig()
        rig.monitor.start()
        rig.monitor.start()
        #expect(rig.installs == 1)
    }

    @Test func stopRemovesAndPublishesFalseIfInside() {
        let rig = Rig()
        rig.monitor.start()
        rig.pointer = CGPoint(x: 50, y: 50)
        rig.monitor.handleMove()
        rig.monitor.stop()
        #expect(rig.removed == [1])
        #expect(rig.calls == [true, false])
    }

    @Test func stopWhenOutsideNoCall() {
        let rig = Rig()
        rig.monitor.start()
        rig.monitor.stop()
        #expect(rig.removed == [1])
        #expect(rig.calls.isEmpty)
    }
}
