import Foundation
import Testing
@testable import CornixGhost

@MainActor
private final class Recorder {
    var updates: [SessionUpdate] = []
    var states: [ConnectionState] { updates.compactMap { if case .state(let s) = $0 { s } else { nil } } }
    var layouts: [VialLayout] { updates.compactMap { if case .layout(let l) = $0 { l } else { nil } } }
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

    private func makeSession() -> KeyboardSession {
        let recorder = recorder
        return KeyboardSession(devices: source, cache: cache, entropy: entropy) { recorder.updates.append($0) }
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
}
