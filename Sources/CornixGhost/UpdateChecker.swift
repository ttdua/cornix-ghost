import Combine
import Foundation

/// The daily update check. While it is switched on, the app asks the Voyager Ghost Worker (worker/)
/// for the newest version at most once per UTC day, sending only "macos" and its own version. The
/// Worker counts those checks per day, platform and version, which is how the number of people using
/// the app is known. Nothing else is sent or stored; the README's "Update check" section says so to
/// users, so keep it in step. The Linux and Windows version does the same in cross/crates/core/src/update.rs.
final class UpdateChecker {
    private let settings: Settings
    private var timer: Timer?
    private var inFlight = false
    private var bag = Set<AnyCancellable>()

    /// No cookies, no cache, nothing kept between checks.
    private static let session = URLSession(configuration: .ephemeral)

    init(settings: Settings) {
        self.settings = settings
    }

    /// A release newer than this one, if the last check found one and checking is on.
    var availableVersion: String? {
        guard settings.checkForUpdates, let latest = settings.latestVersion,
              UpdateChecker.isNewer(latest, than: AppInfo.version) else { return nil }
        return latest
    }

    func start() {
        // Fires right away with the current value, then on every change from the menu.
        settings.$checkForUpdates
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.checkIfDue() }
            .store(in: &bag)
        // Hourly: notices a new UTC day, also after the Mac wakes, and retries a failed check.
        let timer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in self?.checkIfDue() }
        timer.tolerance = 300
        self.timer = timer
    }

    /// `VG_UPDATE_URL` overrides the address (`off` turns the check off). Builds without a version
    /// (`swift run`) don't check unless it is set, so development runs are not counted.
    static var endpoint: URL? {
        if let override = ProcessInfo.processInfo.environment["VG_UPDATE_URL"] {
            return override.isEmpty || override == "off" ? nil : URL(string: override)
        }
        return AppInfo.version == "dev" ? nil : AppInfo.updateCheckURL
    }

    /// Days since 1970 in UTC; the Worker counts by the same day.
    static var today: Int { Int(Date().timeIntervalSince1970 / 86_400) }

    static func request(for endpoint: URL) -> URLRequest? {
        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else { return nil }
        components.queryItems = [
            URLQueryItem(name: "platform", value: "macos"),
            URLQueryItem(name: "version", value: AppInfo.version),
        ]
        guard let url = components.url else { return nil }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        // Just the app and its version; the default user agent would add the Darwin version, and the
        // default Accept-Language the user's languages.
        request.setValue("CornixGhost/\(AppInfo.version)", forHTTPHeaderField: "User-Agent")
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        return request
    }

    /// True when `candidate` is a later x.y.z than `current`. Anything else ("dev", junk) is not newer.
    static func isNewer(_ candidate: String, than current: String) -> Bool {
        guard let a = numbers(candidate), let b = numbers(current) else { return false }
        return b.lexicographicallyPrecedes(a)
    }

    private static func numbers(_ version: String) -> [Int]? {
        var text = Substring(version.trimmingCharacters(in: .whitespaces))
        if text.hasPrefix("v") { text = text.dropFirst() }
        let pieces = text.split(separator: ".", omittingEmptySubsequences: false)
        let parts = pieces.compactMap { Int($0) }
        return pieces.count == 3 && parts.count == 3 ? parts : nil
    }

    private struct Answer: Decodable {
        let latest: String?
    }

    private func checkIfDue() {
        let day = Self.today
        guard settings.checkForUpdates, !inFlight, settings.updateCheckDay != day,
              let endpoint = Self.endpoint, let request = Self.request(for: endpoint) else { return }
        inFlight = true
        Log.debug("Update check: \(request.url?.absoluteString ?? "")")
        let task = Self.session.dataTask(with: request) { [weak self] data, response, error in
            var latest: String?
            var failure: String?
            if let error {
                failure = error.localizedDescription
            } else if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                failure = "HTTP \(http.statusCode)"
            } else if let data, let answer = try? JSONDecoder().decode(Answer.self, from: data) {
                latest = answer.latest
            } else {
                failure = "unreadable answer"
            }
            DispatchQueue.main.async { self?.finish(latest: latest, failure: failure, day: day) }
        }
        task.resume()
    }

    private func finish(latest: String?, failure: String?, day: Int) {
        inFlight = false
        if let failure {
            Log.debug("Update check failed (\(failure)); trying again within the hour")
            return
        }
        // Answered: that's today's one check, even if the Worker didn't know the latest version.
        settings.updateCheckDay = day
        if let latest { settings.latestVersion = latest }
        Log.debug("Update check: newest is \(latest ?? "unknown"), this is \(AppInfo.version)")
    }
}
