import Foundation

enum ConnectionState: Equatable, Sendable {
    case notConnected, usb, bluetooth, pausedForEntropy
}

enum SessionUpdate: Equatable, Sendable {
    case state(ConnectionState)
    case layout(VialLayout)
}

/// Keeps the shown layout in step with the keyboard: identify, show the cache, read in the background, replace if changed.
/// Only `.state` and `.layout` reach the main actor; all HID work and decoding run on the session's actor and detached tasks.
/// No timers: the session reacts to device events, Entropy changes and `reload()` only.
/// `start()`, `stop()` and `reload()` may be called from any thread, `start()` once.
final class KeyboardSession: @unchecked Sendable {
    private let devices: VialDeviceSource
    private let entropy: EntropyWatcher
    private let core: SessionCore
    private let lock = NSLock()
    private var events: AsyncStream<SessionEvent>.Continuation?

    init(devices: VialDeviceSource, cache: LayoutCache, entropy: EntropyWatcher,
         deliver: @escaping @MainActor (SessionUpdate) -> Void) {
        self.devices = devices
        self.entropy = entropy
        core = SessionCore(devices: devices, cache: cache, entropy: entropy, deliver: deliver)
    }

    func start() {
        let (stream, continuation) = AsyncStream<SessionEvent>.makeStream()
        lock.withLock { events = continuation }
        continuation.yield(.start)
        Task.detached { [core] in
            for await event in stream { await core.handle(event) }
            await core.shutdown()
        }
        entropy.onChange = { continuation.yield(.entropy($0)) }
        // Setting the handler replays `.attached` for boards already present (on the transport's queue).
        devices.onEvent = { continuation.yield(.device($0)) }
    }

    /// Forces a read; ignored unless a keyboard is connected and the session is not paused.
    func reload() { send(.reload) }

    func stop() {
        entropy.onChange = nil
        devices.onEvent = nil
        lock.withLock { events }?.finish()
        lock.withLock { events = nil }
    }

    /// Returns once every event sent so far was handled and any running read finished (test hook).
    func settle() async {
        await withCheckedContinuation { continuation in
            if lock.withLock({ events })?.yield(.barrier(continuation)) == nil { continuation.resume() }
        }
    }

    private func send(_ event: SessionEvent) {
        lock.withLock { events }?.yield(event)
    }
}

private enum SessionEvent: @unchecked Sendable {
    case start
    case device(VialTransportEvent)
    case entropy(Bool)
    case reload
    case barrier(CheckedContinuation<Void, Never>)
}

/// The state machine. Every mutation happens here, so events and job results are serialized.
private actor SessionCore {
    private struct Connection {
        let descriptor: VialDescriptor
        let device: VialDevice
        var uid: String?
        var saveable = false
    }

    private let devices: VialDeviceSource
    private let cache: LayoutCache
    private let entropy: EntropyWatcher
    private let deliver: @MainActor (SessionUpdate) -> Void

    private var attached: [VialDescriptor] = []
    private var knownUIDs: [String: String] = [:]
    private var entropyRunning = false
    private var connection: Connection?
    private var job: Task<Void, Never>?
    private var generation = 0
    private var shown: VialLayout?
    private var lastState: ConnectionState?

    init(devices: VialDeviceSource, cache: LayoutCache, entropy: EntropyWatcher,
         deliver: @escaping @MainActor (SessionUpdate) -> Void) {
        self.devices = devices
        self.cache = cache
        self.entropy = entropy
        self.deliver = deliver
    }

    func handle(_ event: SessionEvent) async {
        switch event {
        case .start:
            if let cached = cache.lastUsed() { await show(cached) }
            entropyRunning = entropy.isRunning
            await evaluate()
        case .device(.attached(let descriptor)):
            attached.removeAll { $0.id == descriptor.id }
            attached.append(descriptor)
            await evaluate()
        case .device(.detached(let id)):
            attached.removeAll { $0.id == id }
            knownUIDs[id] = nil
            if connection?.descriptor.id == id { closeConnection() }
            await evaluate()
        case .entropy(let running):
            guard running != entropyRunning else { return }
            entropyRunning = running
            await evaluate()
        case .reload:
            reload()
        case .barrier(let continuation):
            await job?.value
            continuation.resume()
        }
    }

    func shutdown() {
        closeConnection()
    }

    // MARK: Connection

    private func evaluate() async {
        if entropyRunning {
            closeConnection()
            await setState(.pausedForEntropy)
            return
        }
        // Rule 1 of the choice needs a UID: only boards identified earlier in this run have one.
        let candidates = attached.map { descriptor in
            VialDescriptor(id: descriptor.id, product: descriptor.product, transport: descriptor.transport,
                           uid: knownUIDs[descriptor.id])
        }
        guard let pick = DeviceChoice.pick(candidates, lastUsed: cache.lastUsed()?.uid) else {
            closeConnection()
            await setState(.notConnected)
            return
        }
        if connection?.descriptor.id != pick.id {
            await connect(pick)
        } else {
            await setState(Self.state(pick.transport))
        }
    }

    private func connect(_ descriptor: VialDescriptor) async {
        closeConnection()
        let device: VialDevice
        do { device = try devices.open(id: descriptor.id) } catch {
            await setState(.notConnected)
            return
        }
        connection = Connection(descriptor: descriptor, device: device, uid: knownUIDs[descriptor.id])
        await setState(Self.state(descriptor.transport))
        startJob(device: device, knownUID: nil)
    }

    private func closeConnection() {
        generation += 1
        job?.cancel()
        job = nil
        if connection != nil {
            connection = nil
            devices.close()
        }
    }

    private func reload() {
        guard !entropyRunning, let connection else { return }
        job?.cancel()
        generation += 1
        startJob(device: connection.device, knownUID: connection.uid)
    }

    private static func state(_ kind: ConnectionKind) -> ConnectionState {
        kind == .usb ? .usb : .bluetooth
    }

    // MARK: Read job

    /// Identify (unless `uid` is known), show the cache, read the layout. Detached so decoding never occupies the actor.
    private func startJob(device: VialDevice, knownUID: String?) {
        let generation = generation
        job = Task.detached { [self] in
            let client = VialClient(device: device)
            do {
                let uid: String
                if let known = knownUID { uid = known } else { uid = try await client.identify() }
                guard await identified(uid, generation: generation) else { return }
                let layout = try await client.readLayout(uid: uid)
                await finished(layout, generation: generation)
            } catch {
                // A failed identify or read leaves the shown layout and the state as they are.
            }
        }
    }

    private func identified(_ uid: String, generation: Int) async -> Bool {
        guard generation == self.generation, var current = connection else { return false }
        current.uid = uid
        current.saveable = DeviceChoice.isCornix(current.descriptor) || cache.lastUsed()?.uid == uid
        connection = current
        knownUIDs[current.descriptor.id] = uid
        if let cached = cache.load(uid: uid) { await show(cached) }
        return generation == self.generation
    }

    private func finished(_ layout: VialLayout, generation: Int) async {
        guard generation == self.generation, let current = connection else { return }
        // A board that is neither Cornix nor the last-used one is shown but never cached (the cache marks last-used).
        if current.saveable { _ = try? cache.saveIfChanged(layout) }
        await show(layout)
    }

    // MARK: Delivery

    private func show(_ layout: VialLayout) async {
        guard layout != shown else { return }
        shown = layout
        await deliver(.layout(layout))
    }

    private func setState(_ state: ConnectionState) async {
        guard state != lastState else { return }
        lastState = state
        await deliver(.state(state))
    }
}
