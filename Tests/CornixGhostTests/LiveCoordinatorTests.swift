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
        #expect(await coordinator.lockNow())
        #expect(await coordinator.mayBeUnlocked == false)
    }

    @Test func silentLiveEntrySetsMayBeUnlockedAndLockClearsIt() async throws {
        let (coordinator, device, client) = try make(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await settled { await coordinator.mayBeUnlocked })
        #expect(await coordinator.lockNow())
        #expect(device.sent.contains(VialProtocol.lockCommand()))
        #expect(await coordinator.mayBeUnlocked == false)
    }

    @Test func lockedAtConnectOwesNoLock() async throws {
        let (coordinator, device, client) = try make(status: padded([0, 0, 1, 1], fill: 0xFF))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(await coordinator.mayBeUnlocked == false)
        #expect(await coordinator.lockNow())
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

    @Test func quitSeesSilentLiveEntryWhileForwardIsBlocked() async throws {
        let gate = Gate()
        let coordinator = blockedCoordinator(gate)
        // First connect is locked: its `.cached` sits in the blocked forward.
        let first = try make(status: padded([0, 0, 1, 1], fill: 0xFF))
        await coordinator.connected(client: first.2, rows: 8, cols: 7, transport: .bluetooth)
        // Second connect (e.g. matrix size change) finds the keyboard unlocked.
        let second = try make(status: padded([1, 0]))
        let done = Task { await coordinator.connected(client: second.2, rows: 8, cols: 7, transport: .bluetooth) }
        #expect(await settled { await coordinator.mayBeUnlocked })
        #expect(await coordinator.lockNow())
        #expect(second.1.sent.contains(VialProtocol.lockCommand()))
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
        _ = await coordinator.lockNow()
        let (_, device, client) = try make(status: padded([1, 0]))
        await coordinator.connected(client: client, rows: 8, cols: 7, transport: .bluetooth)
        #expect(device.sent.isEmpty)
    }
}
