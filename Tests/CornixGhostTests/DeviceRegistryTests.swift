import Testing
@testable import CornixGhost

@Suite struct DeviceRegistryTests {
    private final class Fake {}

    @Test func removalFindsRecordedIDByObjectNotByID() {
        var registry = DeviceRegistry<Fake>()
        let usb = Fake()
        let inserted = registry.insert(id: "4309036041", device: usb)
        #expect(inserted)
        // On unplug IOKit can no longer report the ID; identity is all that is left.
        let removed = registry.remove(device: usb)
        #expect(removed == "4309036041")
        #expect(registry.device(id: "4309036041") == nil)
    }

    @Test func removingUnknownDeviceDoesNothing() {
        var registry = DeviceRegistry<Fake>()
        _ = registry.insert(id: "1", device: Fake())
        let removed = registry.remove(device: Fake())
        #expect(removed == nil)
        #expect(registry.all.count == 1)
    }

    @Test func duplicateIDOrObjectIsRejected() {
        var registry = DeviceRegistry<Fake>()
        let a = Fake()
        let first = registry.insert(id: "1", device: a)
        let sameID = registry.insert(id: "1", device: Fake())
        let sameObject = registry.insert(id: "2", device: a)
        #expect(first)
        #expect(!sameID)
        #expect(!sameObject)
    }
}
