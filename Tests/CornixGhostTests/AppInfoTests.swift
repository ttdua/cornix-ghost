import Testing
@testable import CornixGhost

@Suite struct AppInfoTests {
    @Test func releasesURL() {
        #expect(AppInfo.releasesURL.absoluteString == "https://github.com/ttdua/cornix-ghost/releases")
    }

    @Test func licenceNoticesNameBothHolders() {
        let notices = AppInfo.licenceNotices
        #expect(notices.contains { $0.contains("Voyager Ghost") && $0.contains("Tomas Bulva") && $0.contains("MIT") })
        #expect(notices.contains { $0.contains("Cornix Ghost") && $0.contains("ttdua") && $0.contains("MIT") })
    }
}
