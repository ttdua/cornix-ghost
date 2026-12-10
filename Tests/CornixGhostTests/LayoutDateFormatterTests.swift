import Foundation
import Testing
@testable import CornixGhost

@Suite struct LayoutDateFormatterTests {
    @Test func formatsFixedDate() {
        let date = Date(timeIntervalSince1970: 1_700_000_000) // 2023-11-14 22:13:20 UTC
        let utc = TimeZone(identifier: "UTC")!
        let en = LayoutDateFormatter.text(for: date, locale: Locale(identifier: "en_US"), timeZone: utc)
        #expect(en == "Layout from Nov 14, 2023")
        let tokyo = LayoutDateFormatter.text(for: date, locale: Locale(identifier: "en_US"),
                                             timeZone: TimeZone(identifier: "Asia/Tokyo")!)
        #expect(tokyo == "Layout from Nov 15, 2023")
    }
}
