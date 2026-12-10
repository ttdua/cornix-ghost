import AppKit
import Foundation
import Testing
@testable import CornixGhost

/// Talks to a real Cornix over USB or Bluetooth. Off by default: set `CORNIX_HW=1` to run it.
/// Read-only, and skipped while Entropy runs (the app must never touch the keyboard then).
/// IOKit cannot be faked, so this is the regression guard for "the transport really receives replies".
@Suite(.serialized) struct HardwareTransportTests {
    private static var enabled: Bool {
        ProcessInfo.processInfo.environment["CORNIX_HW"] == "1" && !entropyRunning
    }

    private static var entropyRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: "com.ergohaven.entropy").isEmpty
    }

    @Test(.enabled(if: HardwareTransportTests.enabled))
    func readsLayoutFromRealKeyboard() async throws {
        let transport = VialTransport()
        let found = AsyncStream<VialDescriptor> { continuation in
            transport.onEvent = { event in
                if case .attached(let descriptor) = event, descriptor.product.localizedCaseInsensitiveContains("cornix") {
                    continuation.yield(descriptor)
                }
            }
        }
        var iterator = found.makeAsyncIterator()
        let descriptor = try #require(await iterator.next(), "no Cornix attached")
        let device = try transport.open(id: descriptor.id)
        defer { transport.close() }
        let client = VialClient(device: device)
        let uid = try await client.identify()
        let layout = try await client.readLayout(uid: uid)
        let fixture = try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: uid)
        #expect(layout.layerCount == fixture.layerCount)
        #expect(layout.rows == 8 && layout.cols == 7)
    }
}
