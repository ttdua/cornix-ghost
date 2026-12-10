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
}
