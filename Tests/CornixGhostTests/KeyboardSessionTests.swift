import Foundation
import Testing
@testable import CornixGhost

@MainActor
private final class Recorder {
    var updates: [SessionUpdate] = []
    var states: [ConnectionState] { updates.compactMap { if case .state(let s) = $0 { s } else { nil } } }
    var layouts: [VialLayout] { updates.compactMap { if case .layout(let l) = $0 { l } else { nil } } }
}

/// Records what the yield hook saw: the close count at call time and the device it got. Called off the main actor.
private final class HookProbe: @unchecked Sendable {
    private let lock = NSLock()
    private var calls: [(closesBefore: Int, device: ObjectIdentifier)] = []
    var count: Int { lock.withLock { calls.count } }
    var all: [(closesBefore: Int, device: ObjectIdentifier)] { lock.withLock { calls } }
    func record(closesBefore: Int, device: VialDevice) {
        lock.withLock { calls.append((closesBefore, ObjectIdentifier(device as AnyObject))) }
    }
}

@MainActor
@Suite struct KeyboardSessionTests {
    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private var cache: LayoutCache { LayoutCache(directory: directory) }
    private let source = FakeDeviceSource()
    private let entropy = FakeEntropyWatcher()
    private let recorder = Recorder()

    private func fixtureLayout() throws -> VialLayout {
        try VialLayout.decode(definition: try Fixtures.definition(), keymap: try Fixtures.keymap(), uid: Fixtures.uid)
    }

    private func edited(_ layout: VialLayout) -> VialLayout {
        var keymap = layout.keymap
        keymap[0][0][0] = 0x0004
        return VialLayout(uid: layout.uid, name: layout.name, firmware: layout.firmware, rows: layout.rows, cols: layout.cols,
                          keymap: keymap, customKeycodes: layout.customKeycodes, kle: layout.kle)
    }

    private func makeSession(beforeYield: @escaping @Sendable (VialDevice) async -> Void = { _ in }) -> KeyboardSession {
        let recorder = recorder
        return KeyboardSession(devices: source, cache: cache, entropy: entropy,
                               deliver: { recorder.updates.append($0) }, beforeYield: beforeYield)
    }

    @Test func cacheThenNoRewrite() async throws {
        try cache.save(try fixtureLayout())
        let before = cache.date(uid: Fixtures.uid)
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        #expect(recorder.layouts == [try fixtureLayout()])
        #expect(recorder.states.last == .usb)
        #expect(cache.date(uid: Fixtures.uid) == before)
    }

    @Test func changedLayoutSaved() async throws {
        let stale = edited(try fixtureLayout())
        try cache.save(stale)
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        #expect(recorder.layouts == [stale, try fixtureLayout()])
        #expect(cache.load(uid: Fixtures.uid) == (try fixtureLayout()))
    }

    @Test func readFailureKeepsLayout() async throws {
        try cache.save(try fixtureLayout())
        source.setDevice { try FakeVialDevice.cornix(fault: .silent(at: 5)) }
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        #expect(recorder.layouts == [try fixtureLayout()])
        #expect(recorder.states.last == .usb)
    }

    @Test func readFailureNoCache() async throws {
        source.setDevice { try FakeVialDevice.cornix(fault: .silent(at: 5)) }
        let session = makeSession()
        session.start()
        source.plug(transport: .bluetooth)
        await session.settle()
        #expect(recorder.layouts.isEmpty)
        #expect(recorder.states.last == .bluetooth)
        #expect(cache.lastUsed() == nil)
    }

    @Test func coldStart() async throws {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        #expect(recorder.layouts == [try fixtureLayout()])
        #expect(cache.lastUsed() == (try fixtureLayout()))
    }

    @Test func reloadForces() async throws {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        let edit = edited(try fixtureLayout())
        try cache.save(edit) // the keyboard "changed" relative to the cache; reload reads it again
        let sentBefore = source.sentCount
        session.reload()
        await session.settle()
        #expect(source.sentCount > sentBefore)
        #expect(recorder.layouts.last == (try fixtureLayout()))
        #expect(cache.load(uid: Fixtures.uid) == (try fixtureLayout()))
    }

    @Test func reloadIgnoredWhenNotConnected() async {
        let session = makeSession()
        session.start()
        session.reload()
        await session.settle()
        #expect(source.openCount == 0)
        #expect(source.sentCount == 0)
    }

    @Test func reloadIgnoredWhenPaused() async {
        entropy.isRunning = true
        let session = makeSession()
        session.start()
        source.plug()
        session.reload()
        await session.settle()
        #expect(source.openCount == 0)
        #expect(source.sentCount == 0)
    }

    @Test func statusFollowsPlug() async {
        let session = makeSession()
        session.start()
        await session.settle()
        source.plug()
        await session.settle()
        source.unplug()
        await session.settle()
        source.plug(transport: .bluetooth)
        await session.settle()
        #expect(recorder.states == [.notConnected, .usb, .notConnected, .bluetooth])
    }

    @Test func entropyAtLaunch() async throws {
        try cache.save(try fixtureLayout())
        entropy.isRunning = true
        source.plug()
        let session = makeSession()
        session.start()
        await session.settle()
        #expect(source.openCount == 0)
        #expect(recorder.states == [.pausedForEntropy])
        #expect(recorder.layouts == [try fixtureLayout()])
    }

    @Test func entropyLaunchWhileConnected() async {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        entropy.set(true)
        await session.settle()
        #expect(source.closeCount == 1)
        #expect(recorder.states.last == .pausedForEntropy)
        let sent = source.sentCount
        source.unplug()
        source.plug()
        await session.settle()
        #expect(source.openCount == 1)
        #expect(source.sentCount == sent)
    }

    @Test func entropyQuitRefreshes() async throws {
        entropy.isRunning = true
        source.plug()
        let session = makeSession()
        session.start()
        await session.settle()
        entropy.set(false)
        await session.settle()
        #expect(source.openCount == 1)
        #expect(recorder.states == [.pausedForEntropy, .usb])
        #expect(recorder.layouts == [try fixtureLayout()])
    }

    @Test func otherBoardNotSaved() async throws {
        let session = makeSession()
        session.start()
        source.plug(product: "Some Keeb")
        await session.settle()
        #expect(recorder.layouts == [try fixtureLayout()])
        #expect(recorder.states.last == .usb)
        #expect(cache.lastUsed() == nil)
        #expect(cache.load(uid: Fixtures.uid) == nil)
    }

    @Test func idleNoTraffic() async {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        let sent = source.sentCount
        let updates = recorder.updates.count
        await session.settle()
        #expect(source.sentCount == sent)
        #expect(recorder.updates.count == updates)
    }

    // MARK: Races (a FakeVialDevice holds one reply until the test releases it)

    /// Opens a device that blocks at request `index` on the first open; later opens are normal.
    private func blockFirstDevice(at index: Int) {
        var first = true
        source.setDevice {
            defer { first = false }
            return try FakeVialDevice.cornix(fault: first ? .block(at: index) : nil)
        }
    }

    private func blockedDevice() async -> FakeVialDevice {
        for _ in 0..<400 where source.openCount == 0 { try? await Task.sleep(for: .milliseconds(5)) }
        let device = source.opened[0]
        await device.waitUntilBlocked()
        return device
    }

    /// Lets a cancelled job that was released finish; it must deliver and save nothing.
    private func letStaleJobEnd() async { try? await Task.sleep(for: .milliseconds(100)) }

    private func otherUIDLayout() throws -> VialLayout {
        let base = try fixtureLayout()
        return VialLayout(uid: "0123456789abcdef", name: base.name, firmware: base.firmware, rows: base.rows, cols: base.cols,
                          keymap: base.keymap, customKeycodes: base.customKeycodes, kle: base.kle)
    }

    @Test func entropyLaunchMidRead() async throws {
        blockFirstDevice(at: 1)
        let session = makeSession()
        session.start()
        source.plug()
        let device = await blockedDevice()
        entropy.set(true)
        await session.flush()
        device.release()
        await letStaleJobEnd()
        await session.settle()
        #expect(recorder.layouts.isEmpty)
        #expect(cache.lastUsedUID() == nil)
        #expect(source.closeCount == 1)
        #expect(recorder.states.last == .pausedForEntropy)
    }

    @Test func unplugMidRead() async throws {
        blockFirstDevice(at: 1)
        let session = makeSession()
        session.start()
        source.plug()
        let device = await blockedDevice()
        source.unplug()
        await session.flush()
        device.release()
        await letStaleJobEnd()
        await session.settle()
        #expect(recorder.layouts.isEmpty)
        #expect(cache.lastUsedUID() == nil)
        #expect(source.closeCount == 1)
        #expect(recorder.states.last == .notConnected)
    }

    @Test func reloadWhileJobRuns() async throws {
        blockFirstDevice(at: 1)
        let session = makeSession()
        session.start()
        source.plug()
        let device = await blockedDevice()
        session.reload()
        await session.flush()
        device.release()
        await session.settle()
        #expect(recorder.layouts == [try fixtureLayout()])
        #expect(cache.lastUsed() == (try fixtureLayout()))
        #expect(recorder.states == [.notConnected, .usb])
    }

    @Test func cornixReplacesOtherBoard() async throws {
        let session = makeSession()
        session.start()
        source.plug(id: "1", product: "Some Keeb")
        await session.settle()
        #expect(cache.lastUsedUID() == nil)
        source.plug(id: "2", product: "Cornix LP")
        await session.settle()
        #expect(source.openCount == 2)
        #expect(source.closeCount == 1)
        #expect(cache.lastUsed() == (try fixtureLayout()))
    }

    @Test func closingOtherBoardRestoresLastUsed() async throws {
        let remembered = try otherUIDLayout()
        try cache.save(remembered)
        let session = makeSession()
        session.start()
        source.plug(product: "Some Keeb")
        await session.settle()
        #expect(recorder.layouts.last == (try fixtureLayout()))
        source.unplug()
        await session.settle()
        #expect(recorder.layouts.last == remembered)
        #expect(cache.lastUsedUID() == remembered.uid)
    }

    @Test func severalCornixKeepLastUsed() async throws {
        let remembered = try otherUIDLayout()
        try cache.save(remembered)
        blockFirstDevice(at: 0)
        let session = makeSession()
        session.start()
        source.plug(id: "1")
        let device = await blockedDevice()
        source.plug(id: "2")
        await session.flush() // both boards are attached before the first identify returns
        device.release()
        await session.settle()
        #expect(cache.lastUsedUID() == remembered.uid)
        #expect(cache.load(uid: Fixtures.uid) == (try fixtureLayout()))
        #expect(recorder.layouts.last == (try fixtureLayout()))
    }

    @Test func knownUIDKeepsConnection() async throws {
        let session = makeSession()
        session.start()
        source.plug(id: "1")
        await session.settle()
        #expect(cache.lastUsedUID() == Fixtures.uid)
        source.plug(id: "2") // same UID is now last used and known for board 1: no switch
        await session.settle()
        #expect(source.openCount == 1)
        source.unplug(id: "1")
        await session.settle()
        #expect(source.openCount == 2)
        #expect(recorder.states.last == .usb)
    }

    // MARK: Manual pause

    @Test func manualPauseWhileConnected() async {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        let sent = source.sentCount
        session.setPaused(true)
        await session.settle()
        #expect(source.closeCount == 1)
        #expect(recorder.states.last == .pausedManually)
        #expect(source.sentCount == sent)
    }

    @Test func manualPauseBeforeAttach() async {
        let session = makeSession()
        session.start()
        session.setPaused(true)
        await session.settle()
        source.plug()
        await session.settle()
        #expect(source.openCount == 0)
        #expect(recorder.states.last == .pausedManually)
    }

    @Test func resumeReconnects() async throws {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        session.setPaused(true)
        await session.settle()
        let sent = source.sentCount
        session.setPaused(false)
        await session.settle()
        #expect(source.openCount == 2)
        #expect(source.sentCount > sent)
        #expect(recorder.states.last == .usb)
        #expect(recorder.layouts.last == (try fixtureLayout()))
    }

    @Test func entropyWinsOverManual() async {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        session.setPaused(true)
        entropy.set(true)
        await session.settle()
        #expect(recorder.states.last == .pausedForEntropy)
    }

    @Test func resumeWhileEntropyRuns() async {
        entropy.isRunning = true
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        session.setPaused(true)
        session.setPaused(false)
        await session.settle()
        #expect(recorder.states.last == .pausedForEntropy)
        #expect(source.openCount == 0)
    }

    @Test func entropyQuitWhileManualPaused() async {
        entropy.isRunning = true
        source.plug()
        let session = makeSession()
        session.start()
        await session.settle()
        session.setPaused(true)
        await session.settle()
        entropy.set(false)
        await session.settle()
        #expect(recorder.states.last == .pausedManually)
        #expect(source.openCount == 0)
    }

    @Test func reloadIgnoredWhenManuallyPaused() async {
        let session = makeSession()
        session.start()
        source.plug()
        await session.settle()
        session.setPaused(true)
        await session.settle()
        let sent = source.sentCount
        session.reload()
        await session.settle()
        #expect(source.sentCount == sent)
        #expect(source.openCount == 1)
    }

    @Test func startsUnpaused() async {
        let first = makeSession()
        first.start()
        source.plug()
        await first.settle()
        first.setPaused(true)
        await first.settle()
        first.stop()
        let second = makeSession()
        second.start()
        await second.settle()
        #expect(source.openCount == 2)
        #expect(recorder.states.last == .usb)
    }

    // MARK: Yield hook

    @Test func hookCalledBeforeClose() async {
        let source = source
        let probe = HookProbe()
        let session = makeSession { device in
            probe.record(closesBefore: source.closeCount, device: device)
        }
        session.start()
        source.plug()
        await session.settle()
        session.setPaused(true)
        await session.settle()
        #expect(probe.all.count == 1)
        #expect(probe.all.first?.closesBefore == 0)
        #expect(probe.all.first?.device == ObjectIdentifier(source.opened[0]))
        #expect(source.closeCount == 1)
    }

    @Test func hookNotCalledWhenNoDevice() async {
        let probe = HookProbe()
        let session = makeSession { probe.record(closesBefore: 0, device: $0) }
        session.start()
        session.setPaused(true)
        await session.settle()
        #expect(probe.count == 0)
    }

    @Test func hookNotCalledOnUnplug() async {
        let probe = HookProbe()
        let session = makeSession { probe.record(closesBefore: 0, device: $0) }
        session.start()
        source.plug()
        await session.settle()
        source.unplug()
        await session.settle()
        #expect(probe.count == 0)
        #expect(source.closeCount == 1)
    }

    @Test func hookNotCalledOnDeviceSwitch() async {
        let probe = HookProbe()
        let session = makeSession { probe.record(closesBefore: 0, device: $0) }
        session.start()
        source.plug(id: "1", product: "Some Keeb")
        await session.settle()
        source.plug(id: "2", product: "Cornix LP")
        await session.settle()
        #expect(source.openCount == 2)
        #expect(source.closeCount == 1)
        #expect(probe.count == 0)
    }

    @Test func hookNotCalledOnShutdown() async {
        let probe = HookProbe()
        let session = makeSession { probe.record(closesBefore: 0, device: $0) }
        session.start()
        source.plug()
        await session.settle()
        session.stop()
        await source.waitForClose(count: 1)
        #expect(source.closeCount == 1)
        #expect(probe.count == 0)
    }
}
