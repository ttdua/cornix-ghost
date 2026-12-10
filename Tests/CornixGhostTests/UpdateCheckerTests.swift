import XCTest
@testable import CornixGhost

final class UpdateCheckerTests: XCTestCase {
    func testNewerVersions() {
        XCTAssertTrue(UpdateChecker.isNewer("0.7.1", than: "0.7.0"))
        XCTAssertTrue(UpdateChecker.isNewer("v0.10.0", than: "0.9.9"), "numbers, not text")
        XCTAssertTrue(UpdateChecker.isNewer("1.0.0", than: "v0.99.99"))
        XCTAssertTrue(UpdateChecker.isNewer(" 1.0.0 ", than: "0.9.0"))
        XCTAssertFalse(UpdateChecker.isNewer("0.7.0", than: "0.7.0"))
        XCTAssertFalse(UpdateChecker.isNewer("0.6.9", than: "0.7.0"))
    }

    func testAnythingThatIsNotAVersionIsNotNewer() {
        for junk in ["dev", "", "1.2", "1.2.3.4", "1.2.x", "1..3", "latest"] {
            XCTAssertFalse(UpdateChecker.isNewer(junk, than: "0.1.0"), junk)
            XCTAssertFalse(UpdateChecker.isNewer("9.9.9", than: junk), junk)
        }
    }

    /// The README's "Update check" section promises that only the system and the version are sent.
    func testTheRequestCarriesOnlyThePlatformAndTheVersion() throws {
        let endpoint = try XCTUnwrap(URL(string: "https://example.test/v1/latest"))
        let request = try XCTUnwrap(UpdateChecker.request(for: endpoint))
        let url = try XCTUnwrap(request.url)
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(components.host, "example.test")
        XCTAssertEqual(components.path, "/v1/latest")
        XCTAssertEqual(components.queryItems, [
            URLQueryItem(name: "platform", value: "macos"),
            URLQueryItem(name: "version", value: AppInfo.version),
        ])
        XCTAssertEqual(request.allHTTPHeaderFields, [
            "User-Agent": "CornixGhost/\(AppInfo.version)",
            "Accept-Language": "en",
        ])
        XCTAssertNil(request.httpBody)
        XCTAssertEqual(request.httpMethod, "GET")
    }

    func testTheAddressCanBeOverriddenOrTurnedOff() {
        let old = ProcessInfo.processInfo.environment["VG_UPDATE_URL"]
        defer {
            if let old { setenv("VG_UPDATE_URL", old, 1) } else { unsetenv("VG_UPDATE_URL") }
        }
        setenv("VG_UPDATE_URL", "off", 1)
        XCTAssertNil(UpdateChecker.endpoint)
        setenv("VG_UPDATE_URL", "", 1)
        XCTAssertNil(UpdateChecker.endpoint)
        setenv("VG_UPDATE_URL", "http://127.0.0.1:8787/v1/latest", 1)
        XCTAssertEqual(UpdateChecker.endpoint?.absoluteString, "http://127.0.0.1:8787/v1/latest")
    }

    func testTheWorkerAddressIsTheSameInBothApps() throws {
        let rust = try String(contentsOf: Fixture.root.appendingPathComponent("cross/crates/core/src/update.rs"), encoding: .utf8)
        XCTAssertTrue(rust.contains("\"\(AppInfo.updateCheckURL.absoluteString)\""), "cross/crates/core/src/update.rs has another ENDPOINT")
    }
}
