import Foundation

/// The "Layout from <date>" menu line, pure so locale and time zone can be fixed in tests.
enum LayoutDateFormatter {
    static func text(for date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let style = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, timeZone: timeZone)
        return "Layout from \(date.formatted(style))"
    }
}
