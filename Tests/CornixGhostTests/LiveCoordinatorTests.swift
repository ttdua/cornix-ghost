import Foundation
import Testing
@testable import CornixGhost

@Suite struct LiveCoordinatorTests {
    private func padded(_ bytes: [UInt8], fill: UInt8 = 0) -> [UInt8] { bytes + [UInt8](repeating: fill, count: 32 - bytes.count) }
    private var timing: LiveTiming {
        LiveTiming(statusInterval: .seconds(60), requestTimeout: .milliseconds(50), retryDelay: .milliseconds(5), retries: 3, maxRecoveries: 3)
    }

    private func make(status: [UInt8]) throws -> (LiveCoordinator, FakeVialDevice, VialClient) {
        let device = try FakeVialDevice.cornix()
        device.setLive(.init(status: status, matrices: [padded([0x02, 0x03])]))
        return (LiveCoordinator(timing: timing) { _ in }, device, VialClient(device: device, timeout: .milliseconds(50)))
    }

    private func settled(_ condition: () async -> Bool) async -> Bool {
        for _ in 0..<400 {
            if await condition() { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return await condition()
    }

    @Test func nothingSentWithoutConnection() async {
        let coordinator = LiveCoordinator { _ in }
        await coordinator.beginUnlock()
        await coordinator.lockForYield()
        #expect(await coordinator.quitNow())
        #expect(await coordinator.mayBeUnlocked == false)
    }

    @Test func silentLiveEntrySetsMayBeUnlockedAndQuitKeepsItUnlocked() async throws {
        let (coordinator, device, client) = try make(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { await coordinator.mayBeUnlocked })
        #expect(await coordinator.quitNow())
        // The keyboard stays unlocked on quit, so the next launch goes live without a hold.
        #expect(!device.sent.contains(VialProtocol.lockCommand()))
    }

    @Test func quitWithLockOptionLocksAfterSilentLiveEntry() async throws {
        let (coordinator, device, client) = try make(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { await coordinator.mayBeUnlocked })
        #expect(await coordinator.quitNow(lockKeyboard: true))
        #expect(device.sent.contains(VialProtocol.lockCommand()))
        #expect(await coordinator.mayBeUnlocked == false)
    }

    @Test func quitDuringAutoUnlockSendsLock() async throws {
        let (coordinator, device, client) = try make(status: padded([0, 0, 1, 1], fill: 0xFF))
        device.setLive(.init(status: padded([0, 0, 1, 1], fill: 0xFF), polls: [padded([0, 1, 6])]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await coordinator.mayBeUnlocked == false)
        #expect(await settled { device.sent.contains(VialProtocol.unlockStartCommand()) })
        #expect(await coordinator.quitNow())
        #expect(device.sent.contains(VialProtocol.lockCommand()))
    }

    @Test func suspendedConnectDoesNotAutoUnlock() async throws {
        let (coordinator, device, client) = try make(status: padded([0, 0, 1, 1], fill: 0xFF))
        await coordinator.setSuspended(.hidden, true)
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(!device.sent.contains(VialProtocol.unlockStartCommand()))
        #expect(await coordinator.quitNow())
        #expect(!device.sent.contains(VialProtocol.lockCommand()))
    }

    @Test func disconnectedClearsWithoutLock() async throws {
        let (coordinator, device, client) = try make(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { await coordinator.mayBeUnlocked })
        await coordinator.disconnected()
        #expect(await coordinator.mayBeUnlocked == false)
        #expect(!device.sent.contains(VialProtocol.lockCommand()))
    }

    // MARK: State independent of delivery

    /// Holds `forward` until opened; bounded so a broken test cannot hang.
    private final class Gate: @unchecked Sendable {
        private let lock = NSLock()
        private var open = false
        private var events: [LiveEvent] = []
        var received: [LiveEvent] { lock.withLock { events } }
        func release() { lock.withLock { open = true } }
        func deliver(_ event: LiveEvent) async {
            for _ in 0..<1000 {
                if lock.withLock({ open }) { break }
                try? await Task.sleep(for: .milliseconds(5))
            }
            lock.withLock { events.append(event) }
        }
    }

    private func blockedCoordinator(_ gate: Gate) -> LiveCoordinator {
        LiveCoordinator(timing: timing) { await gate.deliver($0) }
    }

    @Test func quitDoesNotLockAfterSilentLiveEntryWhileForwardIsBlocked() async throws {
        let gate = Gate()
        let coordinator = blockedCoordinator(gate)
        // First connect is locked: its `.cached` sits in the blocked forward.
        let first = try make(status: padded([0, 0, 1, 1], fill: 0xFF))
        await coordinator.connected(client: first.2, rows: 8, cols: 7, transport: .bluetooth)
        // Second connect (e.g. matrix size change) finds the keyboard unlocked.
        let second = try make(status: padded([1, 0]))
        let done = Task { await coordinator.connected(client: second.2, rows: 8, cols: 7, transport: .bluetooth) }
        #expect(await settled { await coordinator.mayBeUnlocked })
        #expect(await coordinator.quitNow())
        #expect(!second.1.sent.contains(VialProtocol.lockCommand()))
        gate.release()
        await done.value
    }

    @Test func unplugAfterSilentLiveEntryEndsForwardedEventsWithCached() async throws {
        let gate = Gate()
        let coordinator = blockedCoordinator(gate)
        let (_, _, client) = try make(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        await coordinator.disconnected() // the forward of `.live` is still pending
        gate.release()
        #expect(await settled { gate.received.last == .cached })
        #expect(gate.received.first == .live)
    }

    // MARK: Overlapping teardowns

    private final class Collected: @unchecked Sendable {
        private let lock = NSLock()
        private var events: [LiveEvent] = []
        var all: [LiveEvent] { lock.withLock { events } }
        func append(_ event: LiveEvent) { lock.withLock { events.append(event) } }
    }

    @Test func unplugAndReplugDuringSizeChangeTeardownKeepOrder() async throws {
        let collected = Collected()
        let coordinator = LiveCoordinator(timing: timing) { collected.append($0) }
        // Old connection: live, with a slow `02 03` in flight, so stopping it drains for up to 200 ms.
        let old = try FakeVialDevice.cornix()
        old.setLive(.init(status: padded([1, 0]), matrices: [padded([0x02, 0x03])], replyDelay: .milliseconds(200)))
        let oldClient = VialClient(device: old, timeout: .seconds(2))
        await coordinator.connected(client: oldClient, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { old.sent.contains(VialProtocol.matrixCommand()) })
        // Matrix size change: the old `LiveKeys` is still draining while the device goes away and comes back.
        let resize = Task { await coordinator.connected(client: oldClient, rows: 7, cols: 7, transport: .bluetooth) }
        try await Task.sleep(for: .milliseconds(20))
        await coordinator.disconnected()
        let (_, _, newClient) = try make(status: padded([1, 0]))
        await coordinator.connected(client: newClient, rows: 8, cols: 7, transport: .bluetooth)
        await resize.value
        #expect(await settled { collected.all.filter { $0 == .live }.count == 2 })
        try await Task.sleep(for: .milliseconds(100))
        let events = collected.all.filter { $0 != .keys(pressed: []) }
        #expect(events == [.live, .cached, .live])
        // The next unplug still reports `.cached`.
        await coordinator.disconnected()
        #expect(await settled { collected.all.filter { $0 != .keys(pressed: []) }.last == .cached })
        #expect(collected.all.filter { $0 != .keys(pressed: []) } == [.live, .cached, .live, .cached])
    }

    @Test func connectedAfterQuitStartsNothing() async throws {
        let coordinator = LiveCoordinator(timing: timing) { _ in }
        _ = await coordinator.quitNow()
        let (_, device, client) = try make(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(device.sent.isEmpty)
    }
    // MARK: Lock pending signal

    private final class Pending: @unchecked Sendable {
        private let lock = NSLock()
        private var values: [Bool] = []
        var all: [Bool] { lock.withLock { values } }
        func append(_ value: Bool) { lock.withLock { values.append(value) } }
    }

    private func signalled(status: [UInt8]) throws -> (LiveCoordinator, Pending, FakeVialDevice, VialClient) {
        let pending = Pending()
        let (_, device, client) = try make(status: status)
        let coordinator = LiveCoordinator(timing: timing, forward: { _ in }, lockPending: { pending.append($0) })
        return (coordinator, pending, device, client)
    }

    @Test func lockPendingFollowsSilentEntryAndLock() async throws {
        let (coordinator, pending, _, client) = try signalled(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { pending.all.last == true })
        await coordinator.lockForYield()
        #expect(await settled { pending.all.last == false })
        #expect(pending.all == [true, false])
    }

    @Test func declinedAutoFlowKeepsUnlockAvailable() async throws {
        let (coordinator, pending, device, client) = try signalled(status: padded([0, 0, 1, 1], fill: 0xFF))
        device.setLive(.init(status: padded([0, 0, 1, 1], fill: 0xFF), polls: [padded([0, 0, 0])]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { device.sent.contains(VialProtocol.unlockPollCommand()) })
        #expect(!pending.all.contains(true))
        #expect(await coordinator.mayBeUnlocked == false)
        // Unlock… is available again once the flow has ended: it then sends a second `FE 06`.
        let start = VialProtocol.unlockStartCommand()
        #expect(await settled {
            await coordinator.beginUnlock()
            return device.sent.filter { $0 == start }.count >= 2
        })
    }

    @Test func failedPollKeepsLockPendingSignalled() async throws {
        let (coordinator, pending, device, client) = try signalled(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { pending.all.last == true })
        device.setSilent([[0x02, 0x03], [0xFE, 0x05]])
        // Recovery gives up after its re-reads time out; the lock stays owed and nothing says otherwise.
        try await Task.sleep(for: .milliseconds(400))
        #expect(await coordinator.mayBeUnlocked)
        #expect(pending.all == [true])
    }

    @Test func unplugClearsLockPending() async throws {
        let (coordinator, pending, _, client) = try signalled(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { pending.all.last == true })
        await coordinator.disconnected()
        #expect(await settled { pending.all.last == false })
    }
}

