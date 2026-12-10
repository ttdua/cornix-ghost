import Foundation
import SQLite3

enum LayoutError: LocalizedError {
    case notFound(LayoutRef)
    case server(String)

    var errorDescription: String? {
        switch self {
        case .notFound(let ref): return "Layout \(ref) not found on Oryx"
        case .server(let message): return message
        }
    }
}

/// Loads layouts in this order:
///   1. our own cache (revisions are immutable, so a cached revision is final)
///   2. Keymapp's local database (works offline, no network round-trip)
///   3. the public Oryx GraphQL API
enum LayoutStore {
    static let endpoint = URL(string: "https://oryx.zsa.io/graphql")!

    static let query = """
    query getLayout($hashId: String!, $revisionId: String!, $geometry: String) {
      layout(hashId: $hashId, geometry: $geometry, revisionId: $revisionId) {
        hashId
        title
        geometry
        revision {
          hashId
          title
          layers { title position color keys }
          combos { keyIndices layerIdx name trigger }
        }
      }
    }
    """

    static func load(_ ref: LayoutRef, force: Bool = false) async throws -> (OryxLayout, String) {
        if !ref.isLatest && !force {
            if let cached = readCache(ref) { return (cached, "cache") }
            if let local = readKeymapp(revisionId: ref.revisionId) {
                writeCache(local, ref)
                return (local, "Keymapp")
            }
        }
        do {
            let layout = try await fetch(ref)
            writeCache(layout, ref)
            if ref.isLatest {
                writeCache(layout, LayoutRef(hashId: layout.hashId, revisionId: layout.revision.hashId, geometry: ref.geometry))
            }
            return (layout, "Oryx")
        } catch {
            Log.debug("Oryx fetch failed for \(ref): \(error)")
            if let cached = readCache(ref) { return (cached, "cache, offline") }
            if !ref.isLatest, let local = readKeymapp(revisionId: ref.revisionId) { return (local, "Keymapp") }
            throw error
        }
    }

    // MARK: Oryx GraphQL

    private struct GraphQLResponse: Decodable {
        struct Payload: Decodable { let layout: OryxLayout? }
        struct GraphQLError: Decodable { let message: String }
        let data: Payload?
        let errors: [GraphQLError]?
    }

    static func fetch(_ ref: LayoutRef) async throws -> OryxLayout {
        var request = URLRequest(url: endpoint, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "operationName": "getLayout",
            "query": query,
            "variables": ["hashId": ref.hashId, "revisionId": ref.revisionId, "geometry": ref.geometry ?? "voyager"],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        Log.debug("Fetching \(ref) from Oryx")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw LayoutError.server("Oryx returned HTTP \(http.statusCode)")
        }
        let decoded = try JSONDecoder().decode(GraphQLResponse.self, from: data)
        if let message = decoded.errors?.first?.message { throw LayoutError.server(message) }
        guard let layout = decoded.data?.layout else { throw LayoutError.notFound(ref) }
        return layout
    }

    // MARK: Our cache

    static var cacheDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("\(AppInfo.supportDirectoryName)/layouts", isDirectory: true)
    }

    /// Bump when the cached shape changes (v2 added combos, v3 macros).
    private static let cacheVersion = 3

    private static func cacheURL(_ ref: LayoutRef) -> URL {
        cacheDirectory.appendingPathComponent("\(ref.hashId)-\(ref.revisionId)-v\(cacheVersion).json")
    }

    static func readCache(_ ref: LayoutRef) -> OryxLayout? {
        guard let data = try? Data(contentsOf: cacheURL(ref)) else { return nil }
        return try? JSONDecoder().decode(OryxLayout.self, from: data)
    }

    static func writeCache(_ layout: OryxLayout, _ ref: LayoutRef) {
        do {
            try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(layout).write(to: cacheURL(ref), options: .atomic)
        } catch {
            Log.debug("Cache write failed: \(error)")
        }
    }

    // MARK: Keymapp's local database (read-only)

    private struct KeymappRow: Decodable { let layout: OryxLayout }

    static var keymappDatabase: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/.keymapp/keymapp.sqlite3")
    }

    static func readKeymapp(revisionId: String) -> OryxLayout? {
        let path = keymappDatabase.path
        guard FileManager.default.fileExists(atPath: path) else { return nil }

        var db: OpaquePointer?
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            sqlite3_close(db)
            return nil
        }
        defer { sqlite3_close(db) }

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT data FROM revision WHERE revisionId = ?", -1, &stmt, nil) == SQLITE_OK else {
            return nil
        }
        defer { sqlite3_finalize(stmt) }

        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, 1, revisionId, -1, transient)
        guard sqlite3_step(stmt) == SQLITE_ROW, let blob = sqlite3_column_blob(stmt, 0) else { return nil }
        let data = Data(bytes: blob, count: Int(sqlite3_column_bytes(stmt, 0)))
        do {
            return try JSONDecoder().decode(KeymappRow.self, from: data).layout
        } catch {
            Log.debug("Keymapp row for \(revisionId) did not decode: \(error)")
            return nil
        }
    }
}
