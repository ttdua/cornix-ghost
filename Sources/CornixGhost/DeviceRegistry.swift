import Foundation

/// Attached devices, found by object identity as well as by ID.
/// IOKit's removal callback hands over a device whose registry ID can no longer be read (it comes back as 0),
/// so a removal must be matched on the device object the same way attach recorded it.
struct DeviceRegistry<Device: AnyObject> {
    private var entries: [(id: String, device: Device)] = []

    var all: [(id: String, device: Device)] { entries }

    func device(id: String) -> Device? { entries.first { $0.id == id }?.device }

    /// Records a device; false if this ID or this object is already known.
    mutating func insert(id: String, device: Device) -> Bool {
        guard !entries.contains(where: { $0.id == id || $0.device === device }) else { return false }
        entries.append((id, device))
        return true
    }

    /// Forgets a device by object identity and returns its recorded ID.
    mutating func remove(device: Device) -> String? {
        guard let index = entries.firstIndex(where: { $0.device === device }) else { return nil }
        return entries.remove(at: index).id
    }
}
