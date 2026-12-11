import Foundation

enum AppInfo {
    static let name = "Cornix Ghost"
    static let bundleID = "dev.ttdua.cornix-ghost"
    /// Folder name under ~/Library/Application Support.
    static let supportDirectoryName = "CornixGhost"
    static let projectURL = URL(string: "https://github.com/ttdua/cornix-ghost")!
    static let releasesURL = URL(string: "https://github.com/ttdua/cornix-ghost/releases")!
    /// Copyright notices of the MIT-licensed code this app builds on and of the app itself.
    static let licenceNotices = [
        "Voyager Ghost, MIT License, Copyright (c) 2026 Tomas Bulva",
        "Cornix Ghost, MIT License, Copyright (c) 2026 ttdua",
    ]
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    }
}
