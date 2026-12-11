import Foundation
import SwiftUI

/// Frames at about 60 Hz up to `end`, then nothing: a `TimelineView` on it stops ticking by itself once a glow
/// has finished, even though its parent body is not re-evaluated. `end` is rebuilt on every state change.
struct KeyGlowSchedule: TimelineSchedule {
    static let frame: TimeInterval = 1.0 / 60

    let end: Date

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> Entries {
        Entries(origin: startDate, end: end)
    }

    struct Entries: Sequence, IteratorProtocol {
        let origin: Date
        let end: Date
        private var index = 0

        init(origin: Date, end: Date) {
            self.origin = origin
            self.end = end
        }

        mutating func next() -> Date? {
            let date = origin.addingTimeInterval(Double(index) * KeyGlowSchedule.frame)
            guard date <= end else { return nil }
            index += 1
            return date
        }
    }
}
