import AppKit
import Foundation
import SwiftUI
import Testing
@testable import CornixGhost

@Suite struct CardTests {
    private func withSettings<T>(_ body: (CornixGhost.Settings) throws -> T) throws -> T {
        let suite = "cornix-ghost-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        return try body(CornixGhost.Settings(defaults: defaults))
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
        let all = (CardText.welcomeBlocks.flatMap { [$0.title, $0.body] }
            + [CardText.welcomeTitle, CardText.getStarted, CardText.welcomeButton, CardText.closeButton,
               CardText.projectLinkTitle, CardText.aboutName, CardText.aboutVersion] + CardText.aboutNotices)
            .joined(separator: " ")
        for banned in ["HID", "Vial", "test", "fixture", "spike", "0x"] { #expect(!all.contains(banned)) }
        #expect(all.contains("never writes to your keymap"))
        #expect(all.contains("the two keys the overlay shows"))
        #expect(CardText.welcomeButton == "Show Welcome")
        #expect(CardText.welcomeBlocks.count == 3)
        #expect(CardText.aboutNotices.count == 2)
    }

    @Test func accessibilityLabelsExist() {
        #expect(CardText.statusItemLabel == "Cornix Ghost")
        let labels = [CardText.iconLabel, CardText.getStartedLabel, CardText.projectLinkLabel,
                      CardText.welcomeButtonLabel, CardText.closeButtonLabel, CardText.aboutLabel]
        #expect(labels.allSatisfy { !$0.isEmpty })
    }

    /// A welcome controller that stores the flag on every close, like the app's.
    @MainActor private func welcome(_ settings: CornixGhost.Settings) -> CardController {
        CardController(size: NSSize(width: 50, height: 50), onClose: { Welcome.closed(settings: settings) },
                       content: { AnyView(EmptyView()) })
    }

    @MainActor @Test func closedCardIsReleasedAndShowBuildsANewWindow() throws {
        try withSettings { settings in
            let card = welcome(settings)
            card.show()
            let first = card.window
            #expect(first != nil)
            card.close()
            #expect(card.window == nil)
            card.show()
            #expect(card.window != nil && card.window !== first)
            card.close()
        }
    }

    @MainActor @Test func everyClosePathStoresTheFlag() throws {
        try withSettings { settings in
            let card = welcome(settings)
            let paths: [(CardController) -> Void] = [
                { $0.close() },                                 // button callback
                { $0.window?.cancelOperation(nil) },            // Esc
                { $0.window?.close() },                         // plain window close
            ]
            for path in paths {
                settings.hasSeenWelcome = false
                card.show()
                path(card)
                #expect(settings.hasSeenWelcome)
                #expect(card.window == nil)
            }
        }
    }

    @MainActor @Test func reopeningFromAboutLeavesTheFlagAlone() throws {
        try withSettings { settings in
            let card = welcome(settings)
            let about = CardController(size: NSSize(width: 50, height: 50), content: { AnyView(EmptyView()) })
            about.show()
            card.show() // what the About button does
            #expect(!settings.hasSeenWelcome)
            about.close()
            #expect(!settings.hasSeenWelcome)
            card.close()
        }
    }
}
