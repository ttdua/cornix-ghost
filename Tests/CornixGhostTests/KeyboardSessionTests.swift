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

/// Polls `condition` every 5 ms; true as soon as it holds, false after `timeout`.
@MainActor
private func waitUntil(timeout: Duration = .seconds(3), _ condition: () -> Bool) async -> Bool {
    let deadline = ContinuousClock.now + timeout
    while ContinuousClock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return condition()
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
        // The connect-time live status result is delivered by the coordinator's own forwarder, after `settle`.
        #expect(await waitUntil { recorder.updates.contains { if case .live = $0 { true } else { false } } })
        try? await Task.sleep(for: .milliseconds(50))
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
        #expect(await waitUntil { source.openCount > 0 })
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
        session.setPaused(true)
        await session.settle()
        #expect(source.closeCount == 1)
        #expect(recorder.states.last == .pausedManually)
        // Whatever the connect flow had in flight ended with the pause: nothing is sent to a closed device.
        let sent = source.sentCount
        try? await Task.sleep(for: .milliseconds(100))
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
        #expect(await source.waitForClose(count: 1))
        #expect(source.closeCount == 1)
        #expect(probe.count == 0)
    }
}

// MARK: - Live mode

/// Records the reports a device had received when the yield hook ran.
private final class SentAtHook: @unchecked Sendable {
    private let lock = NSLock()
    private var snapshots: [[[UInt8]]] = []
    var all: [[[UInt8]]] { lock.withLock { snapshots } }
    func record(_ device: VialDevice) { lock.withLock { snapshots.append((device as? FakeVialDevice)?.sent ?? []) } }
}

private let liveTestTiming = LiveTiming(statusInterval: .seconds(60), requestTimeout: .milliseconds(50),
                                        retryDelay: .milliseconds(5), retries: 3, maxRecoveries: 3)

@MainActor
@Suite struct KeyboardSessionLiveTests {
    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private var cache: LayoutCache { LayoutCache(directory: directory) }
    private let source = FakeDeviceSource()
    private let entropy = FakeEntropyWatcher()
    private let recorder = Recorder()
    private let hook = SentAtHook()


    private func padded(_ bytes: [UInt8], fill: UInt8 = 0) -> [UInt8] { bytes + [UInt8](repeating: fill, count: 32 - bytes.count) }
    private var lockedScript: FakeVialDevice.LiveScript {
        .init(status: padded([0, 0, 1, 1, 1, 2], fill: 0xFF), polls: [padded([0, 1, 6])], matrices: [padded([0x02, 0x03])])
    }
    private var unlockedScript: FakeVialDevice.LiveScript {
        .init(status: padded([1, 0]), matrices: [padded([0x02, 0x03])])
    }

    private var fe05: [UInt8] { VialProtocol.unlockStatusCommand() }
    private var fe06: [UInt8] { VialProtocol.unlockStartCommand() }
    private var fe08: [UInt8] { VialProtocol.lockCommand() }
    private var matrix: [UInt8] { VialProtocol.matrixCommand() }

    private func makeSession(_ script: FakeVialDevice.LiveScript?, timing: LiveTiming = liveTestTiming) -> KeyboardSession {
        source.setDevice {
            let device = try FakeVialDevice.cornix()
            device.setLive(script)
            return device
        }
        let recorder = recorder
        let hook = hook
        return KeyboardSession(devices: source, cache: cache, entropy: entropy,
                               deliver: { recorder.updates.append($0) }, beforeYield: { hook.record($0) }, liveTiming: timing)
    }

    private var liveEvents: [LiveEvent] { recorder.updates.compactMap { if case .live(let e) = $0 { e } else { nil } } }
    private var device: FakeVialDevice { source.opened[0] }
    private func count(_ command: [UInt8]) -> Int { source.opened.flatMap(\.sent).filter { $0 == command }.count }

    private func wait(timeout: Duration = .seconds(3), until condition: () -> Bool) async -> Bool {
        await waitUntil(timeout: timeout, condition)
    }

    private func waitFor(_ event: LiveEvent, after index: Int = 0) async -> Bool {
        await wait { liveEvents.dropFirst(index).contains(event) }
    }

    /// Connects with `script` and waits for the first live event (`.live` or `.cached`).
    private func connect(_ script: FakeVialDevice.LiveScript?, timing: LiveTiming = liveTestTiming,
                         transport: ConnectionKind = .usb) async -> KeyboardSession {
        let session = makeSession(script, timing: timing)
        session.start()
        source.plug(transport: transport)
        await session.settle()
        #expect(await wait { !liveEvents.isEmpty })
        return session
    }

    private func quiet() async { try? await Task.sleep(for: .milliseconds(150)) }

    // MARK: Connect

    @Test func lockedConnectStartsUnlockWithoutUserAction() async {
        let session = await connect(lockedScript)
        #expect(await wait { count(fe06) == 1 })
        #expect(await wait { liveEvents.contains(.unlocking(keys: [MatrixPosition(row: 1, col: 1), MatrixPosition(row: 1, col: 2)], remaining: 6)) })
        session.stop()
    }

    @Test func declinedAutoFlowIsCachedAndNotRetried() async {
        var script = lockedScript
        script.polls = [padded([0, 0, 0])]
        let session = await connect(script)
        #expect(await waitFor(.cached))
        await quiet()
        #expect(count(fe06) == 1)
        #expect(!lockPendingUpdates.contains(true))
        session.stop()
    }

    @Test func entropyDuringAutoUnlockSendsLock() async {
        let session = await connect(lockedScript)
        #expect(await wait { count(fe06) == 1 })
        entropy.set(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(hook.all.first?.contains(fe08) == true)
        #expect(source.sentAtClose.first?.contains(fe08) == true)
        session.stop()
    }

    @Test func pausedKeyboardOpensNoDeviceAndSendsNoUnlock() async {
        let session = makeSession(lockedScript)
        session.start()
        session.setPaused(true)
        source.plug()
        await session.settle()
        await quiet()
        #expect(source.sentCount == 0)
        #expect(count(fe06) == 0)
        session.stop()
    }

    @Test func suspendedAtConnectSendsNoUnlock() async {
        let session = makeSession(lockedScript)
        session.start()
        session.setSuspended(.hidden, true)
        source.plug()
        await session.settle()
        #expect(await waitFor(.cached))
        await quiet()
        #expect(count(fe06) == 0)
        session.stop()
    }

    @Test func unlockedAtConnectGoesLive() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        #expect(count(fe06) == 0)
        session.stop()
    }

    @Test func unlockedAtConnectWithCacheGoesLive() async throws {
        try cache.save(try VialLayout.decode(definition: try Fixtures.definition(), keymap: try Fixtures.keymap(), uid: Fixtures.uid))
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        #expect(liveEvents == [.live])
        session.stop()
    }

    @Test func statusFailureStaysCached() async {
        let script = lockedScript
        let session = makeSession(script)
        source.setDevice {
            let device = try FakeVialDevice.cornix()
            device.setLive(script)
            device.setSilent([[0xFE, 0x05]])
            return device
        }
        session.start()
        source.plug()
        #expect(await waitFor(.cached))
        await quiet()
        #expect(count(fe06) == 0)
        // Nothing is owed after a failed status read at connect, so no recovery re-reads `FE 05`.
        #expect(count(fe05) == 1)
        session.stop()
    }

    @Test func layoutReadSendsOnlyReadCommands() async {
        let session = makeSession(lockedScript)
        session.start()
        session.setSuspended(.hidden, true) // locked and suspended: connect reads the layout and nothing more
        source.plug()
        await session.settle()
        #expect(await waitFor(.cached))
        let sent = device.sent
        #expect(!sent.contains(fe06))
        #expect(!sent.contains(fe08))
        #expect(!sent.contains(matrix))
        session.stop()
    }

    @Test func noCacheStartsAfterFirstRead() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        let sent = device.sent
        let lastRead = sent.lastIndex { $0[0] == 0x12 || ($0[0] == 0xFE && $0[1] <= 0x02) }
        let status = sent.firstIndex(of: fe05)
        #expect(lastRead != nil && status != nil && status! > lastRead!)
        session.stop()
    }

    @Test func dimensionChangeRecreatesLive() async throws {
        let base = try VialLayout.decode(definition: try Fixtures.definition(), keymap: try Fixtures.keymap(), uid: Fixtures.uid)
        try cache.save(VialLayout(uid: base.uid, name: base.name, firmware: base.firmware, rows: base.rows - 1, cols: base.cols,
                                  keymap: base.keymap, customKeycodes: base.customKeycodes, kle: base.kle))
        let session = await connect(unlockedScript)
        #expect(await wait { liveEvents.filter { $0 == .live }.count == 2 })
        #expect(liveEvents == [.live, .keys(pressed: []), .cached, .live])
        session.stop()
    }

    @Test func liveWithNoKeysMovingPublishesNothing() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        await quiet()
        #expect(!liveEvents.contains { if case .keys = $0 { true } else { false } })
        session.stop()
    }

    // MARK: beginUnlock

    @Test func beginUnlockWhenConnectedAndLocked() async {
        var script = lockedScript
        script.polls = [padded([0, 0, 0])] // the automatic flow is declined first
        let session = await connect(script)
        #expect(await waitFor(.cached))
        device.setLive(lockedScript)
        session.beginUnlock()
        #expect(await wait { count(fe06) == 2 })
        #expect(await wait { liveEvents.contains(.unlocking(keys: [MatrixPosition(row: 1, col: 1), MatrixPosition(row: 1, col: 2)], remaining: 6)) })
        session.beginUnlock()
        await quiet()
        #expect(count(fe06) == 2)
        session.stop()
    }

    @Test func beginUnlockIgnoredWhenNotConnected() async {
        let session = makeSession(lockedScript)
        session.start()
        session.beginUnlock()
        await session.settle()
        await quiet()
        #expect(source.sentCount == 0)
        session.stop()
    }

    @Test func beginUnlockIgnoredWhenPaused() async {
        let session = await connect(lockedScript)
        #expect(await wait { count(fe06) == 1 })
        session.setPaused(true)
        await session.settle()
        let sent = source.sentCount
        session.beginUnlock()
        await session.settle()
        await quiet()
        #expect(source.sentCount == sent)
        #expect(count(fe06) == 1)
        session.stop()
    }

    @Test func beginUnlockIgnoredWhenAlreadyLive() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.beginUnlock()
        await session.settle()
        await quiet()
        #expect(count(fe06) == 0)
        session.stop()
    }

    // MARK: Yield

    @Test func entropyWhileLiveLocksBeforeHookAndClose() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        entropy.set(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(hook.all.count == 1)
        #expect(hook.all[0].contains(fe08))
        #expect(source.sentAtClose[0].contains(fe08))
        #expect(count(fe08) == 1)
        #expect(recorder.states.last == .pausedForEntropy)
        #expect(await wait { liveEvents.last == .cached })
        session.stop()
    }

    @Test func manualPauseWhileLiveLocksBeforeHookAndClose() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.setPaused(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(hook.all.count == 1)
        #expect(hook.all[0].contains(fe08))
        #expect(source.sentAtClose[0].contains(fe08))
        #expect(await wait { liveEvents.last == .cached })
        session.stop()
    }

    /// A key held when the pause comes: the main actor sees the highlight cleared, then cached mode.
    @Test(arguments: [true, false])
    func pauseWithKeyHeldClearsHighlights(entropyLaunches: Bool) async {
        var script = unlockedScript
        script.matrices = [padded([0x02, 0x03, 0x00, 0x06])]
        let session = await connect(script)
        let held: Set<MatrixPosition> = [MatrixPosition(row: 1, col: 1), MatrixPosition(row: 1, col: 2)]
        #expect(await waitFor(.keys(pressed: held)))
        if entropyLaunches { entropy.set(true) } else { session.setPaused(true) }
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(await wait { liveEvents.last == .cached })
        #expect(liveEvents.suffix(2) == [.keys(pressed: []), .cached])
        #expect(count(fe08) == 1)
        session.stop()
    }

    @Test func pauseInCachedModeSendsNoLock() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        device.setLive(lockedScript)
        session.setSuspended(.hidden, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        session.setSuspended(.hidden, false)
        #expect(await waitFor(.cached))
        session.setPaused(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(count(fe08) == 0)
        #expect(hook.all.count == 1)
        session.stop()
    }

    @Test func failedLockDoesNotBlockHookOrClose() async {
        let script = unlockedScript
        let session = makeSession(script)
        source.setDevice {
            let device = try FakeVialDevice.cornix()
            device.setLive(script)
            device.setSilent([[0xFE, 0x08]])
            return device
        }
        session.start()
        source.plug()
        #expect(await waitFor(.live))
        entropy.set(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(hook.all.count == 1)
        #expect(count(fe08) == 1)
        #expect(recorder.states.last == .pausedForEntropy)
        session.stop()
    }

    @Test func unplugWhileLiveSendsNoLock() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        source.unplug()
        await session.settle()
        #expect(await source.waitForClose(count: 1))
        #expect(count(fe08) == 0)
        #expect(hook.all.isEmpty)
        session.stop()
    }

    @Test func unplugWhileUnlockingSendsNoLock() async {
        let session = await connect(lockedScript)
        #expect(await wait { count(fe06) == 1 })
        source.unplug()
        await session.settle()
        #expect(await source.waitForClose(count: 1))
        #expect(count(fe08) == 0)
        #expect(hook.all.isEmpty)
        #expect(await waitFor(.cached))
        session.stop()
    }

    @Test func deviceSwitchWhileLiveSendsNoLock() async {
        let session = makeSession(unlockedScript)
        session.start()
        source.plug(id: "1", product: "Some Keeb") // a Cornix plugged later displaces it
        await session.settle()
        #expect(await waitFor(.live))
        source.plug(id: "2", product: "Cornix LP", transport: .bluetooth)
        #expect(await wait { source.openCount == 2 })
        await session.settle()
        #expect(source.openCount == 2)
        #expect(count(fe08) == 0)
        // The old device is closed and no longer polled.
        let polled = source.opened[0].sent.count
        await quiet()
        #expect(source.opened[0].sent.count == polled)
        session.stop()
    }

    // MARK: Suspension

    @Test(arguments: [SuspendReason.hidden, .sleeping, .screenLocked])
    func suspensionStopsRequestsWithoutLock(reason: SuspendReason) async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.setSuspended(reason, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        await quiet()
        let sent = device.sent.count
        await quiet()
        #expect(device.sent.count == sent)
        #expect(count(fe08) == 0)
        session.stop()
    }

    @Test func wakeStillUnlockedResumesWithoutUnlock() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.setSuspended(.sleeping, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        let statusReads = count(fe05)
        session.setSuspended(.sleeping, false)
        #expect(await wait { count(fe05) == statusReads + 1 })
        let polls = count(matrix)
        #expect(await wait { count(matrix) > polls })
        #expect(count(fe06) == 0)
        #expect(!liveEvents.dropFirst().contains(.cached))
        session.stop()
    }

    @Test func wakeLockedFallsBackToCached() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.setSuspended(.screenLocked, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        device.setLive(lockedScript)
        session.setSuspended(.screenLocked, false)
        #expect(await waitFor(.cached))
        #expect(count(fe06) == 0)
        session.stop()
    }

    @Test func severalReasonsResumeOnlyWhenAllClear() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.setSuspended(.hidden, true)
        session.setSuspended(.sleeping, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        let statusReads = count(fe05)
        session.setSuspended(.sleeping, false)
        await quiet()
        #expect(count(fe05) == statusReads)
        session.setSuspended(.hidden, false)
        #expect(await wait { count(fe05) == statusReads + 1 })
        session.stop()
    }

    // MARK: stopForQuit

    @Test func stopForQuitWhileLiveLeavesKeyboardUnlocked() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        let start = ContinuousClock.now
        session.stopForQuit(timeout: .seconds(2)) // blocks the main actor, like applicationWillTerminate
        #expect(ContinuousClock.now - start < .seconds(2))
        #expect(count(fe08) == 0)
    }

    @Test func stopForQuitWhileSuspendedLeavesKeyboardUnlocked() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.setSuspended(.sleeping, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        session.stopForQuit(timeout: .seconds(2))
        #expect(count(fe08) == 0)
    }

    @Test func stopForQuitWithLockOptionWhileLiveLocks() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.stopForQuit(timeout: .seconds(2), lockKeyboard: true)
        #expect(count(fe08) == 1)
    }

    @Test func stopForQuitWithLockOptionWhileSuspendedLocks() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        session.setSuspended(.sleeping, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        session.stopForQuit(timeout: .seconds(2), lockKeyboard: true)
        #expect(count(fe08) == 1)
    }

    @Test func stopForQuitWithLockOptionInCachedModeSendsNothing() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        device.setLive(lockedScript)
        session.setSuspended(.hidden, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        session.setSuspended(.hidden, false)
        #expect(await waitFor(.cached))
        session.stopForQuit(timeout: .seconds(2), lockKeyboard: true)
        #expect(count(fe08) == 0)
    }

    @Test func stopForQuitWithLockOptionAfterFailedPollLocks() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        device.setSilent([[0x02, 0x03], [0xFE, 0x05]])
        #expect(await waitFor(.cached, after: 1))
        session.stopForQuit(timeout: .seconds(2), lockKeyboard: true)
        #expect(count(fe08) == 1)
    }

    @Test func stopForQuitInCachedModeSendsNothing() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        device.setLive(lockedScript)
        session.setSuspended(.hidden, true)
        #expect(await wait { liveEvents.contains(.keys(pressed: [])) })
        session.setSuspended(.hidden, false)
        #expect(await waitFor(.cached))
        session.stopForQuit(timeout: .seconds(2))
        #expect(count(fe08) == 0)
    }

    @Test func stopForQuitWhileUnlockingEndsTheCountdown() async {
        let session = await connect(lockedScript)
        #expect(await wait { count(fe06) == 1 })
        session.stopForQuit(timeout: .seconds(2))
        #expect(count(fe08) == 1)
    }

    // MARK: Entry window (the connect-time `FE 05` is still pending)

    /// Unlocked board whose live replies take 1 s, so the entry status read stays in flight for a while.
    private var slowUnlockedScript: FakeVialDevice.LiveScript {
        var script = unlockedScript
        script.replyDelay = .seconds(1)
        return script
    }

    private func startWithEntryPending() async -> KeyboardSession {
        let session = makeSession(slowUnlockedScript, timing: { var t = liveTestTiming; t.requestTimeout = .seconds(2); return t }())
        session.start()
        source.plug()
        #expect(await wait { count(fe05) == 1 })
        return session
    }

    /// The entry read has not answered yet: nothing went live, so no poll was sent.
    private func entryStillPending() -> Bool {
        count(fe05) == 1 && count(matrix) == 0 && !liveEvents.contains(.live)
    }

    @Test func quitWhileEntryStatusPendingSendsNoLock() async {
        let session = await startWithEntryPending()
        #expect(entryStillPending())
        // Off the main actor: the lock waits for the pending `FE 05`, and other main-actor tests must not stall meanwhile.
        await Task.detached { session.stopForQuit(timeout: .seconds(3)) }.value
        #expect(count(fe08) == 0)
        #expect(count(fe06) == 0)
    }

    @Test func entropyWhileEntryStatusPendingLocksBeforeHookAndClose() async {
        let session = await startWithEntryPending()
        #expect(entryStillPending())
        entropy.set(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(hook.all.count == 1)
        #expect(hook.all.first?.contains(fe08) == true)
        #expect(source.sentAtClose.first?.contains(fe08) == true)
        await quiet()
        let sent = device.sent
        let lock = sent.firstIndex(of: fe08)
        #expect(lock != nil && !sent[lock!...].contains(matrix))
        session.stop()
    }

    @Test func stopForQuitDeliversNothingBeforeLock() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        let before = recorder.updates.count
        session.stopForQuit(timeout: .seconds(2))
        await quiet()
        #expect(recorder.updates.count == before)
    }

    // MARK: Failed poll

    @Test func failedPollWithStatusStillFailingKeepsLockPendingForYield() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        let statusReads = count(fe05)
        // `02 03` and `FE 05` stay silent through the pause; `FE 08` still gets through.
        device.setSilent([[0x02, 0x03], [0xFE, 0x05]])
        #expect(await waitFor(.cached, after: 1))
        // One recovery makes `retries` (3) re-reads; wait until all three were sent and have timed out.
        #expect(await wait { count(fe05) == statusReads + 3 })
        await quiet()
        #expect(count(fe05) == statusReads + 3)
        #expect(liveEvents.filter { $0 == .live }.count == 1)
        // Quit leaves the keyboard alone, but a pause (Entropy) still owes the lock.
        entropy.set(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        #expect(liveEvents.filter { $0 == .live }.count == 1)
        #expect(count(fe08) == 1)
    }

    @Test func failedPollThenUnlockedReturnsToLive() async {
        var timing = liveTestTiming
        timing.retryDelay = .milliseconds(150)
        let session = await connect(unlockedScript, timing: timing)
        #expect(await waitFor(.live))
        device.setSilent([[0x02, 0x03]])
        #expect(await waitFor(.cached, after: 1))
        device.setSilent([])
        // At least one return to live; under load the 50 ms test timeout may fail and recover again.
        #expect(await wait { liveEvents.filter { $0 == .live }.count >= 2 })
        session.stop()
    }

    @Test func failedPollThenLockedClearsPendingLock() async {
        var timing = liveTestTiming
        timing.retryDelay = .milliseconds(150)
        let session = await connect(unlockedScript, timing: timing)
        #expect(await waitFor(.live))
        device.setSilent([[0x02, 0x03]])
        #expect(await waitFor(.cached, after: 1))
        device.setLive(lockedScript)
        device.setSilent([])
        await quiet()
        await quiet()
        session.stopForQuit(timeout: .seconds(2))
        #expect(count(fe08) == 0)
    }

    // MARK: Bounded quit

    /// Live with a 2 s request timeout, far longer than the 100 ms quit bound, and `FE 08` never answered:
    /// only the semaphore in `stopForQuit` can end the call in time.
    private func liveWithSilentLock() async -> KeyboardSession {
        var timing = liveTestTiming
        timing.requestTimeout = .seconds(2)
        let session = await connect(unlockedScript, timing: timing)
        #expect(await waitFor(.live))
        device.setSilent([[0xFE, 0x08]])
        return session
    }

    @Test func stopForQuitIsBoundedWhenLockNeverAnswers() async {
        let session = await liveWithSilentLock()
        let start = ContinuousClock.now
        session.stopForQuit(timeout: .milliseconds(100)) // on the main actor
        #expect(ContinuousClock.now - start < .milliseconds(400))
    }

    @Test func stopForQuitIsBoundedOffTheMainActor() async {
        let session = await liveWithSilentLock()
        let elapsed = await Task.detached { () -> Duration in
            let start = ContinuousClock.now
            session.stopForQuit(timeout: .milliseconds(100))
            return ContinuousClock.now - start
        }.value
        #expect(elapsed < .milliseconds(400))
    }
    // MARK: Quit while a poll hangs

    /// Live with the production request timeout, then the next `02 03` never answers. Returns once that poll
    /// is in flight, with its send time.
    private func liveWithHungPoll() async -> (KeyboardSession, ContinuousClock.Instant) {
        var timing = liveTestTiming
        timing.requestTimeout = LiveTiming().requestTimeout
        let session = await connect(unlockedScript, timing: timing)
        #expect(await waitFor(.live))
        #expect(await wait { count(matrix) > 0 })
        device.setSilent([[0x02, 0x03]])
        let polls = count(matrix)
        #expect(await wait { count(matrix) > polls })
        return (session, device.sentAt.last!)
    }

    @Test func quitIsBoundedWhilePollHangs() async {
        let (session, _) = await liveWithHungPoll()
        let start = ContinuousClock.now
        session.stopForQuit(timeout: .milliseconds(300)) // on the main actor, like applicationWillTerminate
        #expect(device.firstSendTime(of: fe08) == nil)
        #expect(ContinuousClock.now - start < .milliseconds(450))
    }

    @Test func quitIsBoundedWhilePollHangsOffTheMainActor() async {
        let (session, _) = await liveWithHungPoll()
        let start = ContinuousClock.now
        await Task.detached { session.stopForQuit(timeout: .milliseconds(300)) }.value
        #expect(device.firstSendTime(of: fe08) == nil)
        #expect(ContinuousClock.now - start < .milliseconds(450))
    }

    /// Yielding is not bounded by quit, so it lets the hung poll time out instead of abandoning it.
    @Test func entropyWhilePollHangsWaitsForThePollBeforeLock() async {
        let (session, pollSent) = await liveWithHungPoll()
        entropy.set(true)
        #expect(await source.waitForClose(count: 1))
        await session.settle()
        let written = device.firstSendTime(of: fe08)
        #expect(written != nil)
        if let written { #expect(written - pollSent >= LiveTiming().requestTimeout) }
        #expect(hook.all.first?.contains(fe08) == true)
        session.stop()
    }

    @Test func quitWithoutHungPollSendsNoLock() async {
        var timing = liveTestTiming
        timing.requestTimeout = LiveTiming().requestTimeout
        let session = await connect(unlockedScript, timing: timing)
        #expect(await waitFor(.live))
        #expect(await wait { count(matrix) > 2 })
        session.stopForQuit(timeout: .milliseconds(300))
        await quiet()
        #expect(count(fe08) == 0)
    }

    // MARK: Lock pending reaches the main actor

    private var lockPendingUpdates: [Bool] {
        recorder.updates.compactMap { if case .lockPending(let p) = $0 { p } else { nil } }
    }

    @Test func failedPollDeliversLockPendingWhileCached() async {
        let session = await connect(unlockedScript)
        #expect(await waitFor(.live))
        #expect(await wait { lockPendingUpdates.last == true })
        device.setSilent([[0x02, 0x03], [0xFE, 0x05]])
        #expect(await waitFor(.cached, after: 1))
        await quiet()
        #expect(lockPendingUpdates.last == true)
        // The session ignores Unlock… while a lock is owed.
        session.beginUnlock()
        await session.flush()
        await quiet()
        #expect(count(fe06) == 0)
        session.stop()
    }

    @Test func lockedAtConnectDeliversNoPendingLock() async {
        let session = await connect(lockedScript)
        #expect(await wait { count(fe06) == 1 })
        await quiet()
        #expect(!lockPendingUpdates.contains(true))
        session.stop()
    }
}

