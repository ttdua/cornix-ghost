import Foundation

/// When the first-run welcome shows. Reopening it from About never touches the flag.
enum Welcome {
    static func shouldShow(hasSeen: Bool) -> Bool { !hasSeen }

    /// Closing the welcome, by button or Esc, means the user has seen it.
    static func closed(settings: Settings) { settings.hasSeenWelcome = true }
}

/// The words on the two cards, kept apart from the views so they can be checked.
enum CardText {
    struct Block: Equatable {
        var symbol: String
        var title: String
        var body: String
    }

    static let welcomeTitle = "Welcome to Cornix Ghost"
    static let welcomeBlocks = [
        Block(symbol: "keyboard", title: "See your layers",
              body: "Cornix Ghost is an overlay that shows the layer and the keys of your Cornix LP keyboard on screen."),
        Block(symbol: "cable.connector", title: "Connect once",
              body: "Plug the keyboard in once so the app can read its layout. It remembers the layout afterwards."),
        Block(symbol: "lock.open", title: "Live keys is optional",
              body: "To light up keys as you press them, hold the two keys the overlay shows, once, to unlock it. The app never writes to your keymap."),
    ]
    static let statusItemLabel = AppInfo.name
    static let iconLabel = "\(AppInfo.name) icon"
    static let getStartedLabel = "Get started and close the welcome"
    static let projectLinkLabel = "Open the \(AppInfo.name) project page"
    static let welcomeButtonLabel = "Show the welcome again"
    static let closeButtonLabel = "Close About"
    static let aboutLabel = "About \(AppInfo.name)"
    static let getStarted = "Get Started"

    static let projectLinkTitle = "Project page"
    static let welcomeButton = "Show Welcome"
    static let closeButton = "Close"

    static var aboutName: String { AppInfo.name }
    static var aboutVersion: String { "Version \(AppInfo.version)" }
    static var aboutNotices: [String] { AppInfo.licenceNotices }
}
