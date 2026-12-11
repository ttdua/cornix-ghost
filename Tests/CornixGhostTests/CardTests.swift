import AppKit
import Foundation
import Testing
@testable import CornixGhost

@Suite struct CardTests {
    private func withSettings<T>(_ body: (Settings) throws -> T) throws -> T {
        let suite = "cornix-ghost-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        return try body(Settings(defaults: defaults))
    }

    @Test func welcomeShowsOnlyUntilSeen() {
        #expect(Welcome.shouldShow(hasSeen: false))
        #expect(!Welcome.shouldShow(hasSeen: true))
    }

    @Test func closingStoresTheFlag() throws {
        try withSettings { settings in
            #expect(Welcome.shouldShow(hasSeen: settings.hasSeenWelcome))
            Welcome.closed(settings: settings)
            #expect(settings.hasSeenWelcome)
        }
    }

    @MainActor @Test func cardWindowIsBorderlessAndClear() {
        let window = CardWindow(size: NSSize(width: 100, height: 100), content: NSView())
        #expect(!window.styleMask.contains(.titled))
        #expect(!window.isOpaque)
        #expect(window.backgroundColor == .clear)
        #expect(window.canBecomeKey)
        #expect(!window.ignoresMouseEvents)
        #expect(window.level.rawValue > NSWindow.Level.statusBar.rawValue)
    }

    @Test func textMentionsOnlyPlainWords() {
        let all = (CardText.welcomeBlocks.flatMap { [$0.title, $0.body] } + [CardText.welcomeTitle]).joined(separator: " ")
        for banned in ["HID", "Vial", "test", "fixture", "spike", "0x"] { #expect(!all.contains(banned)) }
        #expect(all.contains("never writes to your keymap"))
        #expect(CardText.welcomeBlocks.count == 3)
        #expect(CardText.aboutNotices.count == 2)
    }
}
