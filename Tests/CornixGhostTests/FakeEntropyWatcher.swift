import Foundation
@testable import CornixGhost

final class FakeEntropyWatcher: EntropyWatcher, @unchecked Sendable {
    var isRunning: Bool
    var onChange: ((Bool) -> Void)?

    init(running: Bool = false) { isRunning = running }

    func set(_ running: Bool) {
        isRunning = running
        onChange?(running)
    }
}
