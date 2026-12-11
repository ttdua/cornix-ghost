import Foundation
import Testing
@testable import CornixGhost

@Suite struct LivePacingTests {
    @Test func usbIsCappedAtSixtyHertz() {
        #expect(LivePacing.minInterval(.usb) == .seconds(1) / 60)
    }

    @Test func bluetoothIsReplyPaced() {
        #expect(LivePacing.minInterval(.bluetooth) == .zero)
    }

    @Test func diffSplitsPressedAndReleased() {
        let a = MatrixPosition(row: 0, col: 1), b = MatrixPosition(row: 2, col: 3), c = MatrixPosition(row: 4, col: 5)
        let changes = PressedDiff.changes(old: [a, b], new: [b, c])
        #expect(changes.pressed == [c])
        #expect(changes.released == [a])
    }

    @Test func equalSetsHaveNoChanges() {
        let a = MatrixPosition(row: 0, col: 1)
        let changes = PressedDiff.changes(old: [a], new: [a])
        #expect(changes.pressed.isEmpty && changes.released.isEmpty)
    }
}
