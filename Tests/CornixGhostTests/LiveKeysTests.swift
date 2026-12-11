import Foundation
import Testing
@testable import CornixGhost

/// Drains `LiveKeys.events` in order and lets tests wait for a condition.
final class EventLog: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [LiveEvent] = []
    private var task: Task<Void, Never>?

    init(_ events: AsyncStream<LiveEvent>) {
        task = Task { [self] in
            for await event in events { lock.withLock { items.append(event) } }
        }
    }

    var all: [LiveEvent] { lock.withLock { items } }

    /// Returns once the stream has finished and every event it carried is in `all`; call after `stop()`.
    func drain() async { await task?.value }

    func wait(timeout: Duration = .seconds(3), until condition: ([LiveEvent]) -> Bool) async -> Bool {
        let deadline = ContinuousClock.now + timeout
        while ContinuousClock.now < deadline {
            if condition(all) { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return condition(all)
    }

    func wait(for event: LiveEvent) async -> Bool { await wait { $0.contains(event) } }
}

/// Virtual time: `sleep` advances it instantly, so tests see the exact pacing the loops ask for.
final class VirtualClock: Clock, @unchecked Sendable {
    struct Instant: InstantProtocol {
        var offset: Duration
        func advanced(by duration: Duration) -> Instant { Instant(offset: offset + duration) }
        func duration(to other: Instant) -> Duration { other.offset - offset }
        static func < (lhs: Instant, rhs: Instant) -> Bool { lhs.offset < rhs.offset }
    }

    private let lock = NSLock()
    private var time = Duration.zero
    private var requested: [Duration] = []

    var now: Instant { Instant(offset: lock.withLock { time }) }
    var minimumResolution: Duration { .zero }
    var sleeps: [Duration] { lock.withLock { requested } }

    func sleep(until deadline: Instant, tolerance: Duration?) async throws {
        try Task.checkCancellation()
        lock.withLock {
            requested.append(deadline.offset - time)
            time = max(time, deadline.offset)
        }
        await Task.yield()
    }
}

/// Stamps each request start with the clock reading.
final class StampingDevice: VialDevice, @unchecked Sendable {
    let inner: VialDevice
    let clock: VirtualClock
    private let lock = NSLock()
    private var stamps: [(report: [UInt8], at: Duration)] = []

    init(_ inner: VialDevice, clock: VirtualClock) {
        self.inner = inner
        self.clock = clock
    }

    func starts(of command: [UInt8]) -> [Duration] { lock.withLock { stamps.filter { $0.report == command }.map(\.at) } }
    var allStarts: [Duration] { lock.withLock { stamps.map(\.at) } }

    func exchange(_ report: [UInt8], timeout: Duration) async throws -> [UInt8] {
        lock.withLock { stamps.append((report, clock.now.offset)) }
        return try await inner.exchange(report, timeout: timeout)
    }
}

@Suite struct LiveKeysTests {
    private static let keyA = MatrixPosition(row: 1, col: 1)
    private static let keyS = MatrixPosition(row: 1, col: 2)
    private static let holdKeys = [keyA, keyS]

    private func padded(_ bytes: [UInt8], fill: UInt8 = 0) -> [UInt8] { bytes + [UInt8](repeating: fill, count: 32 - bytes.count) }
    private var lockedStatus: [UInt8] { padded([0, 0, 1, 1, 1, 2], fill: 0xFF) }
    private var unlockedStatus: [UInt8] { padded([1, 0]) }
    private var heldMatrix: [UInt8] { padded([0x02, 0x03, 0x00, 0x06]) }
    private var idleMatrix: [UInt8] { padded([0x02, 0x03]) }

    private func fake(_ script: FakeVialDevice.LiveScript, fault: FakeVialDevice.Fault? = nil) throws -> FakeVialDevice {
        let device = try FakeVialDevice.cornix(fault: fault)
        device.setLive(script)
        return device
    }

    private func make(
        _ device: VialDevice,
        transport: ConnectionKind = .bluetooth,
        timeout: Duration = .milliseconds(500),
        statusInterval: Duration = .seconds(60),
        clock: any Clock<Duration> = ContinuousClock()
    ) -> (LiveKeys, EventLog) {
        let keys = LiveKeys(
            client: VialClient(device: device, timeout: timeout), rows: 8, cols: 7, transport: transport,
            statusInterval: statusInterval, clock: clock
        )
        return (keys, EventLog(keys.events))
    }

    private func count(_ command: [UInt8], in device: FakeVialDevice) -> Int { device.sent.filter { $0 == command }.count }

    // MARK: Unlock flow

    @Test func unlockSucceeds() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6]), padded([1, 0, 0])], matrices: [idleMatrix]))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        #expect(await log.wait(for: .live))
        #expect(log.all == [.unlocking(keys: Self.holdKeys, remaining: nil), .unlocking(keys: Self.holdKeys, remaining: 6), .live])
        #expect(device.sent.prefix(4) == [
            VialProtocol.unlockStatusCommand(), VialProtocol.unlockStartCommand(),
            VialProtocol.unlockPollCommand(), VialProtocol.unlockPollCommand(),
        ])
        await keys.stop()
    }

    @Test func countdownBounces() async throws {
        let polls = [2, 1, 2].map { padded([0, 1, UInt8($0)]) } + [padded([1, 0, 0])]
        let device = try fake(.init(status: lockedStatus, polls: polls, matrices: [idleMatrix]))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        #expect(await log.wait(for: .live))
        let remaining = log.all.compactMap { event -> Int? in
            if case .unlocking(_, let value?) = event { return value }
            return nil
        }
        #expect(remaining == [2, 1, 2])
        await keys.stop()
    }

    @Test func cancelSendsNoLock() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])]))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        await keys.cancelUnlock()
        #expect(await log.wait(for: .cached))
        #expect(count(VialProtocol.lockCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func cancelWhileExchangeInFlightWaitsForIt() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])], replyDelay: .milliseconds(60)))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        let start = ContinuousClock.now
        await keys.cancelUnlock()
        #expect(ContinuousClock.now - start < .milliseconds(200))
        #expect(await log.wait(for: .cached))
        #expect(count(VialProtocol.lockCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func startFailureFallsBackToCached() async throws {
        let device = try fake(.init(status: lockedStatus), fault: .silent(at: 1))
        let (keys, log) = make(device, timeout: .milliseconds(50))
        await keys.beginUnlock()
        #expect(await log.wait(for: .cached))
        #expect(log.all == [.cached])
        #expect(count(VialProtocol.lockCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func notInProgressWhileLockedFallsBackToCached() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 0, 0])]))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        #expect(await log.wait(for: .cached))
        #expect(log.all == [.unlocking(keys: Self.holdKeys, remaining: nil), .cached])
        await keys.stop()
    }

    @Test func secondBeginUnlockSendsNoSecondStart() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])], replyDelay: .milliseconds(20)))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        await keys.beginUnlock()
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        await keys.beginUnlock()
        #expect(count(VialProtocol.unlockStartCommand(), in: device) == 1)
        #expect(count(VialProtocol.unlockStatusCommand(), in: device) == 1)
        await keys.cancelUnlock()
        await keys.stop()
    }

    // MARK: Poll loop

    @Test func publishesOnlyDiffs() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [heldMatrix]))
        let (keys, log) = make(device)
        await keys.enterIfUnlocked()
        let matrixCommand = VialProtocol.matrixCommand()
        for _ in 0..<500 where device.sent.filter({ $0 == matrixCommand }).count < 4 { try await Task.sleep(for: .milliseconds(2)) }
        await keys.stop()
        await log.drain()
        #expect(device.sent.filter { $0 == matrixCommand }.count >= 3)
        #expect(log.all.filter { if case .keys = $0 { return true } else { return false } } == [.keys(pressed: [Self.keyA, Self.keyS]), .keys(pressed: [])])
        #expect(log.all.first == .live)
    }

    @Test func usbRequestStartsAreAtLeastOneSixtiethApart() async throws {
        let clock = VirtualClock()
        let fakeDevice = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]))
        let device = StampingDevice(fakeDevice, clock: clock)
        let (keys, log) = make(device, transport: .usb, statusInterval: .milliseconds(50), clock: clock)
        await keys.enterIfUnlocked()
        _ = await log.wait(until: { _ in clock.sleeps.count >= 20 })
        await keys.stop()
        let starts = device.allStarts
        #expect(device.starts(of: VialProtocol.unlockStatusCommand()).count >= 3)
        #expect(starts.count >= 20)
        let gaps = zip(starts, starts.dropFirst()).map { $1 - $0 }
        #expect(gaps.min()! >= .seconds(1) / 60)
    }

    @Test func bluetoothNeverSleeps() async throws {
        let clock = VirtualClock()
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]))
        let (keys, _) = make(device, transport: .bluetooth, clock: clock)
        await keys.enterIfUnlocked()
        let matrixCommand = VialProtocol.matrixCommand()
        for _ in 0..<500 where device.sent.filter({ $0 == matrixCommand }).count < 20 { try await Task.sleep(for: .milliseconds(2)) }
        await keys.stop()
        #expect(device.sent.filter { $0 == matrixCommand }.count >= 20)
        #expect(clock.sleeps.isEmpty)
    }

    /// Each matrix request starts only once the previous reply (held 30 ms) arrived, with no pacing sleep in between.
    @Test func bluetoothRequestStartsFollowReplies() async throws {
        let replyDelay = Duration.milliseconds(30)
        let clock = VirtualClock()
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix], replyDelay: replyDelay))
        let (keys, _) = make(device, transport: .bluetooth, clock: clock)
        await keys.enterIfUnlocked()
        let matrixCommand = VialProtocol.matrixCommand()
        for _ in 0..<1000 where count(matrixCommand, in: device) < 8 { try await Task.sleep(for: .milliseconds(5)) }
        await keys.stop()
        let starts = zip(device.sent, device.sentAt).filter { $0.0 == matrixCommand }.map(\.1)
        #expect(starts.count >= 8)
        let gaps = zip(starts, starts.dropFirst()).map { $1 - $0 }
        // The fake delivers no earlier than `replyDelay`; a small margin absorbs timer coalescing.
        #expect(gaps.allSatisfy { $0 >= replyDelay - .milliseconds(2) })
        // Generous bound: the next request follows the reply, not an extra interval.
        #expect(gaps.allSatisfy { $0 < replyDelay + .milliseconds(250) })
        #expect(clock.sleeps.isEmpty)
    }

    @Test func lockNoticedWhileIdle() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]))
        let (keys, log) = make(device, transport: .usb, statusInterval: .milliseconds(50))
        await keys.enterIfUnlocked()
        #expect(await log.wait(for: .live))
        device.setLive(.init(status: lockedStatus, matrices: [idleMatrix]))
        #expect(await log.wait(for: .cached))
        #expect(log.all == [.live, .keys(pressed: []), .cached])
        #expect(await keys.lastEnd == .locked)
        await keys.stop()
    }

    @Test func pollTimeoutEmitsEmptyKeysThenCached() async throws {
        // Requests: 0 = FE 05, 1 = first matrix read (never answered).
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]), fault: .silent(at: 1))
        let (keys, log) = make(device, timeout: .milliseconds(50))
        await keys.enterIfUnlocked()
        #expect(await log.wait(for: .cached))
        #expect(log.all == [.live, .keys(pressed: []), .cached])
        #expect(await keys.lastEnd == .failed)
        await keys.stop()
    }

    @Test func lockedAtConnectStartsUnlock() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])]))
        let (keys, log) = make(device)
        #expect(await keys.enterIfUnlocked() == .unlocking)
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        #expect(count(VialProtocol.unlockStartCommand(), in: device) == 1)
        await keys.stop()
    }

    @Test func recoverIfUnlockedNeverStartsFlow() async throws {
        let device = try fake(.init(status: lockedStatus))
        let (keys, log) = make(device)
        #expect(await keys.recoverIfUnlocked() == false)
        #expect(await log.wait(for: .cached))
        #expect(device.sent == [VialProtocol.unlockStatusCommand()])
        await keys.stop()
    }

    @Test func statusFailureSendsNoUnlockStart() async throws {
        let device = try fake(.init(status: lockedStatus), fault: .silent(at: 0))
        let (keys, log) = make(device, timeout: .milliseconds(50))
        #expect(await keys.enterIfUnlocked() == .cached)
        #expect(await log.wait(for: .cached))
        #expect(count(VialProtocol.unlockStartCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func suspendedConnectSendsNoUnlockStart() async throws {
        let device = try fake(.init(status: lockedStatus))
        let (keys, log) = make(device)
        await keys.suspend()
        #expect(await keys.enterIfUnlocked() == .cached)
        #expect(await log.wait(for: .cached))
        #expect(count(VialProtocol.unlockStartCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func declinedAutoFlowNotRetried() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 0, 0])]))
        let (keys, log) = make(device)
        #expect(await keys.enterIfUnlocked() == .unlocking)
        #expect(await log.wait(for: .cached))
        try await Task.sleep(for: .milliseconds(50))
        #expect(count(VialProtocol.unlockStartCommand(), in: device) == 1)
        await keys.stop()
    }

    @Test func autoUnlockSucceedsThenPolls() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([1, 0, 0])], matrices: [heldMatrix]))
        let (keys, log) = make(device)
        #expect(await keys.enterIfUnlocked() == .unlocking)
        #expect(await log.wait(for: .keys(pressed: [Self.keyA, Self.keyS])))
        await keys.stop()
    }

    @Test func stopDuringFlowSendsNoLockForTheFlow() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])]))
        let (keys, log) = make(device)
        #expect(await keys.enterIfUnlocked() == .unlocking)
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        await keys.stop()
        #expect(count(VialProtocol.lockCommand(), in: device) == 0)
    }

    @Test func resumePublishesStillHeldKeys() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [heldMatrix]))
        let (keys, log) = make(device, transport: .usb)
        await keys.enterIfUnlocked()
        let held = LiveEvent.keys(pressed: [Self.keyA, Self.keyS])
        #expect(await log.wait(for: held))
        await keys.suspend()
        #expect(await log.wait { $0.last == .keys(pressed: []) })
        await keys.resume()
        #expect(await log.wait { $0.filter { $0 == held }.count == 2 })
        #expect(count(VialProtocol.lockCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func resumeWhenLockedGoesCached() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]))
        let (keys, log) = make(device, transport: .usb)
        await keys.enterIfUnlocked()
        await keys.suspend()
        device.setLive(.init(status: lockedStatus))
        await keys.resume()
        #expect(await log.wait(for: .cached))
        await keys.stop()
    }

    @Test func lockFollowsInFlightPollWithoutQuarantine() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix], replyDelay: .milliseconds(60)))
        let (keys, log) = make(device)
        await keys.enterIfUnlocked()
        let matrixCommand = VialProtocol.matrixCommand()
        for _ in 0..<500 where device.sent.filter({ $0 == matrixCommand }).count < 2 { try await Task.sleep(for: .milliseconds(2)) }
        let start = ContinuousClock.now
        await keys.lock()
        let elapsed = ContinuousClock.now - start
        // A cancelled exchange would add the gate's 250 ms quarantine on top of the two replies.
        #expect(elapsed < .milliseconds(300))
        #expect(device.sent.last == VialProtocol.lockCommand())
        #expect(await log.wait(for: .cached))
        #expect(await log.wait { $0.contains(.keys(pressed: [])) })
        await keys.stop()
    }

    @Test func lockFailureIsNotThrown() async throws {
        // Request 0 is the FE 08, which never gets an answer.
        let device = try fake(.init(status: lockedStatus), fault: .silent(at: 0))
        let (keys, log) = make(device, timeout: .milliseconds(50))
        await keys.lock()
        #expect(await log.wait(for: .cached))
        #expect(device.sent == [VialProtocol.lockCommand()])
        await keys.stop()
    }

    // MARK: Reentrancy

    /// Waits until `count` requests of `command` have been sent.
    private func waitForSent(_ command: [UInt8], count wanted: Int, in device: FakeVialDevice) async {
        for _ in 0..<1000 where self.count(command, in: device) < wanted { try? await Task.sleep(for: .milliseconds(2)) }
    }

    private func settle() async { try? await Task.sleep(for: .milliseconds(300)) }

    @Test func stopDuringPendingStatusLeavesNoLoop() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix], replyDelay: .milliseconds(80)))
        let (keys, _) = make(device)
        let entering = Task { await keys.enterIfUnlocked() }
        await waitForSent(VialProtocol.unlockStatusCommand(), count: 1, in: device)
        await keys.stop()
        _ = await entering.value
        await settle()
        #expect(count(VialProtocol.matrixCommand(), in: device) == 0)
        await keys.enterIfUnlocked()
        await keys.beginUnlock()
        await keys.resume()
        await settle()
        #expect(device.sent == [VialProtocol.unlockStatusCommand()])
    }

    @Test func lockDuringPendingResumeStatusStartsNoLoop() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]))
        let (keys, log) = make(device)
        await keys.enterIfUnlocked()
        await keys.suspend()
        device.setLive(.init(status: unlockedStatus, matrices: [idleMatrix], replyDelay: .milliseconds(80)))
        let resuming = Task { await keys.resume() }
        await waitForSent(VialProtocol.unlockStatusCommand(), count: 2, in: device)
        let locked = await keys.lock()
        await resuming.value
        await settle()
        #expect(locked)
        #expect(device.sent.last == VialProtocol.lockCommand())
        #expect(await log.wait { $0.last == .cached })
        await keys.stop()
    }

    @Test func lockDuringPendingEntryStatusStartsNoLoop() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix], replyDelay: .milliseconds(80)))
        let (keys, _) = make(device)
        let entering = Task { await keys.enterIfUnlocked() }
        await waitForSent(VialProtocol.unlockStatusCommand(), count: 1, in: device)
        await keys.lock()
        _ = await entering.value
        await settle()
        #expect(device.sent.last == VialProtocol.lockCommand())
        #expect(count(VialProtocol.matrixCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func suspendDuringUnlockDefersPolling() async throws {
        let device = try fake(.init(
            status: lockedStatus, polls: [padded([0, 1, 6]), padded([1, 0, 0])], matrices: [idleMatrix], replyDelay: .milliseconds(40)
        ))
        let (keys, log) = make(device, transport: .usb)
        await keys.beginUnlock()
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        await keys.suspend()
        #expect(await log.wait(for: .live))
        await settle()
        #expect(count(VialProtocol.matrixCommand(), in: device) == 0)
        device.setLive(.init(status: unlockedStatus, matrices: [idleMatrix]))
        await keys.resume()
        await waitForSent(VialProtocol.matrixCommand(), count: 2, in: device)
        #expect(count(VialProtocol.matrixCommand(), in: device) >= 2)
        await keys.stop()
    }

    @Test func suspendDuringEntryStatusDefersPolling() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix], replyDelay: .milliseconds(80)))
        let (keys, _) = make(device)
        let entering = Task { await keys.enterIfUnlocked() }
        await waitForSent(VialProtocol.unlockStatusCommand(), count: 1, in: device)
        await keys.suspend()
        _ = await entering.value
        await settle()
        #expect(count(VialProtocol.matrixCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func resumeRacingSuspendKeepsFreshKeys() async throws {
        // Requests: 0 = FE 05, 1 = first matrix read (held keys), 2 = second matrix read, held back by the device.
        let device = try fake(.init(status: unlockedStatus, matrices: [heldMatrix]), fault: .block(at: 2))
        let (keys, log) = make(device, transport: .usb)
        await keys.enterIfUnlocked()
        let held = LiveEvent.keys(pressed: [Self.keyA, Self.keyS])
        #expect(await log.wait(for: held))
        await device.waitUntilBlocked()
        let suspending = Task { await keys.suspend() }
        try await Task.sleep(for: .milliseconds(20))
        let resuming = Task { await keys.resume() }
        try await Task.sleep(for: .milliseconds(20))
        // Both are parked behind the held read; the clear must still land before the new keys.
        device.release()
        await suspending.value
        await resuming.value
        #expect(await log.wait { $0.filter { $0 == held }.count == 2 })
        try await Task.sleep(for: .milliseconds(100))
        #expect(log.all.last == held)
        await keys.stop()
    }

    @Test func concurrentLocksSendOneLock() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix], replyDelay: .milliseconds(60)))
        let (keys, log) = make(device)
        await keys.enterIfUnlocked()
        await waitForSent(VialProtocol.matrixCommand(), count: 1, in: device)
        let first = Task { await keys.lock() }
        await waitForSent(VialProtocol.matrixCommand(), count: 1, in: device)
        let second = Task { await keys.lock() }
        let results = await (first.value, second.value)
        #expect(results.0 && results.1)
        await settle()
        let lockIndex = device.sent.firstIndex(of: VialProtocol.lockCommand())!
        #expect(count(VialProtocol.lockCommand(), in: device) == 1)
        #expect(!device.sent[lockIndex...].contains(VialProtocol.matrixCommand()))
        #expect(await log.wait { $0.last == .cached })
        await keys.stop()
    }

    @Test func concurrentLocksShareFailure() async throws {
        let device = try fake(.init(status: lockedStatus, replyDelay: .milliseconds(40)), fault: .silent(at: 0))
        let (keys, _) = make(device, timeout: .milliseconds(80))
        let first = Task { await keys.lock() }
        await waitForSent(VialProtocol.lockCommand(), count: 1, in: device)
        let second = Task { await keys.lock() }
        let results = await (first.value, second.value)
        #expect(results.0 == false && results.1 == false)
        #expect(count(VialProtocol.lockCommand(), in: device) == 1)
        await keys.stop()
    }

    @Test func suspendDuringLockStaysSuspendedAfterwards() async throws {
        let device = try fake(.init(status: lockedStatus, replyDelay: .milliseconds(60)))
        let (keys, _) = make(device, transport: .usb)
        let locking = Task { await keys.lock() }
        await waitForSent(VialProtocol.lockCommand(), count: 1, in: device)
        await keys.suspend()
        #expect(await locking.value)
        device.setLive(.init(status: unlockedStatus, matrices: [idleMatrix]))
        await keys.enterIfUnlocked()
        await settle()
        #expect(count(VialProtocol.matrixCommand(), in: device) == 0)
        await keys.stop()
    }

    @Test func resumeDuringLockClearsSuspendedFlag() async throws {
        let device = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]))
        let (keys, _) = make(device, transport: .usb)
        await keys.enterIfUnlocked()
        await keys.suspend()
        device.setLive(.init(status: lockedStatus, replyDelay: .milliseconds(60)))
        let locking = Task { await keys.lock() }
        await waitForSent(VialProtocol.lockCommand(), count: 1, in: device)
        await keys.resume()
        #expect(await locking.value)
        device.setLive(.init(status: unlockedStatus, matrices: [idleMatrix]))
        await keys.enterIfUnlocked()
        await waitForSent(VialProtocol.matrixCommand(), count: 2, in: device)
        #expect(count(VialProtocol.matrixCommand(), in: device) >= 2)
        await keys.stop()
    }

    @Test func stopDuringUnlockEndsStopped() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])]))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        await keys.stop()
        #expect(await keys.lastEnd == .stopped)
        #expect(count(VialProtocol.lockCommand(), in: device) == 0)
    }

    @Test func lockReportsFailure() async throws {
        let device = try fake(.init(status: lockedStatus), fault: .silent(at: 0))
        let (keys, _) = make(device, timeout: .milliseconds(50))
        #expect(await keys.lock() == false)
        #expect(await keys.lastEnd == .failed)
        await keys.stop()
        let ok = try fake(.init(status: lockedStatus))
        let (keys2, _) = make(ok)
        #expect(await keys2.lock())
        #expect(await keys2.lastEnd == .stopped)
        await keys2.stop()
    }

    @Test func lockDuringUnlockSendsLockAndNoMorePolls() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])]))
        let (keys, log) = make(device)
        await keys.beginUnlock()
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        #expect(await keys.lock())
        await settle()
        #expect(device.sent.last == VialProtocol.lockCommand())
        #expect(log.all.last == .cached)
        await keys.stop()
    }

    @Test func failedEntryStatusDoesNotOverrideStartedUnlock() async throws {
        let device = try fake(.init(status: lockedStatus, polls: [padded([0, 1, 6])]), fault: .silent(at: 0))
        let (keys, log) = make(device, timeout: .milliseconds(80))
        let entering = Task { await keys.enterIfUnlocked() }
        await waitForSent(VialProtocol.unlockStatusCommand(), count: 1, in: device)
        await keys.beginUnlock()
        _ = await entering.value
        #expect(await log.wait(for: .unlocking(keys: Self.holdKeys, remaining: 6)))
        #expect(!log.all.contains(.cached))
        #expect(await keys.lastEnd == nil)
        await keys.cancelUnlock()
        await keys.stop()
    }

    @Test func periodicStatusFailureEndsFailed() async throws {
        let inner = try fake(.init(status: unlockedStatus, matrices: [idleMatrix]))
        let device = FlakyStatusDevice(inner)
        let (keys, log) = make(device, transport: .usb, statusInterval: .milliseconds(30))
        await keys.enterIfUnlocked()
        #expect(await log.wait(for: .cached))
        #expect(log.all == [.live, .keys(pressed: []), .cached])
        #expect(await keys.lastEnd == .failed)
        await keys.stop()
    }
}

/// Answers the first `FE 05` and fails every later one.
final class FlakyStatusDevice: VialDevice, @unchecked Sendable {
    let inner: VialDevice
    private let lock = NSLock()
    private var statusReads = 0

    init(_ inner: VialDevice) { self.inner = inner }

    func exchange(_ report: [UInt8], timeout: Duration) async throws -> [UInt8] {
        if report == VialProtocol.unlockStatusCommand() {
            let n = lock.withLock { () -> Int in statusReads += 1; return statusReads }
            if n > 1 { throw VialTransportError.timeout }
        }
        return try await inner.exchange(report, timeout: timeout)
    }
}
