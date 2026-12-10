import Foundation

// Shape of a layout as returned by the Oryx GraphQL API (and cached by Keymapp).
// Decoding is deliberately lenient: unknown or malformed fields are dropped
// instead of failing the whole layout.

struct OryxModifiers: Codable, Equatable {
    var leftCtrl: Bool?
    var leftShift: Bool?
    var leftAlt: Bool?
    var leftGui: Bool?
    var rightCtrl: Bool?
    var rightShift: Bool?
    var rightAlt: Bool?
    var rightGui: Bool?

    var ctrl: Bool { leftCtrl == true || rightCtrl == true }
    var shift: Bool { leftShift == true || rightShift == true }
    var alt: Bool { leftAlt == true || rightAlt == true }
    var gui: Bool { leftGui == true || rightGui == true }

    /// macOS-ordered modifier glyphs, e.g. "⌃⇧".
    var symbols: String {
        (ctrl ? "⌃" : "") + (alt ? "⌥" : "") + (shift ? "⇧" : "") + (gui ? "⌘" : "")
    }
}

/// One keystroke of a macro.
struct OryxMacroStep: Codable, Equatable {
    var code: String?
    var modifiers: OryxModifiers?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = c.lenient(String.self, .code)
        modifiers = c.lenient(OryxModifiers.self, .modifiers)
    }
}

/// A macro: Oryx stores it on an action whose `code` is `KC_TRANSPARENT`, and pads `keys`
/// with `KC_TRANSPARENT` steps.
struct OryxMacro: Codable, Equatable {
    var keys: [OryxMacroStep]?
    var name: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        keys = (c.lenient([OryxMacroStep?].self, .keys) ?? []).compactMap { $0 }
        name = c.lenient(String.self, .name)
    }
}

struct OryxAction: Codable, Equatable {
    var code: String?
    var layer: Int?
    var color: String?
    var modifiers: OryxModifiers?
    var description: String?
    var macro: OryxMacro?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = c.lenient(String.self, .code)
        layer = c.lenient(Int.self, .layer)
        color = c.lenient(String.self, .color)
        modifiers = c.lenient(OryxModifiers.self, .modifiers)
        description = c.lenient(String.self, .description)
        macro = c.lenient(OryxMacro.self, .macro)
    }
}

struct OryxKey: Codable, Equatable {
    var tap: OryxAction?
    var hold: OryxAction?
    var doubleTap: OryxAction?
    var tapHold: OryxAction?
    var customLabel: String?
    var icon: String?
    var emoji: String?
    var glowColor: String?

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tap = c.lenient(OryxAction.self, .tap)
        hold = c.lenient(OryxAction.self, .hold)
        doubleTap = c.lenient(OryxAction.self, .doubleTap)
        tapHold = c.lenient(OryxAction.self, .tapHold)
        customLabel = c.lenient(String.self, .customLabel)
        icon = c.lenient(String.self, .icon)
        emoji = c.lenient(String.self, .emoji)
        glowColor = c.lenient(String.self, .glowColor)
    }
}

struct OryxLayer: Codable, Equatable {
    var title: String
    var position: Int
    var color: String?
    var keys: [OryxKey]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        position = c.lenient(Int.self, .position) ?? 0
        title = c.lenient(String.self, .title) ?? "Layer \(position)"
        color = c.lenient(String.self, .color)
        let raw = c.lenient([OryxKey?].self, .keys) ?? []
        keys = raw.map { $0 ?? OryxKey() }
    }

    func key(at index: Int) -> OryxKey? {
        keys.indices.contains(index) ? keys[index] : nil
    }
}

/// A combo: pressing all `keyIndices` together (on layer `layerIdx`) fires `trigger`.
struct OryxCombo: Codable, Equatable {
    var keyIndices: [Int]
    var layerIdx: Int?
    var name: String?
    var trigger: OryxAction?

    init(keyIndices: [Int], layerIdx: Int?, name: String?, trigger: OryxAction?) {
        self.keyIndices = keyIndices
        self.layerIdx = layerIdx
        self.name = name
        self.trigger = trigger
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        keyIndices = c.lenient([Int].self, .keyIndices) ?? []
        layerIdx = c.lenient(Int.self, .layerIdx)
        name = c.lenient(String.self, .name)
        trigger = c.lenient(OryxAction.self, .trigger)
    }
}

struct OryxRevision: Codable, Equatable {
    var hashId: String
    var title: String?
    var layers: [OryxLayer]
    var combos: [OryxCombo]?

    var sortedLayers: [OryxLayer] { layers.sorted { $0.position < $1.position } }

    init(hashId: String, title: String?, layers: [OryxLayer], combos: [OryxCombo]?) {
        self.hashId = hashId
        self.title = title
        self.layers = layers
        self.combos = combos
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        hashId = try c.decode(String.self, forKey: .hashId)
        title = c.lenient(String.self, .title)
        layers = try c.decode([OryxLayer].self, forKey: .layers)
        combos = (c.lenient([OryxCombo?].self, .combos) ?? []).compactMap { $0 }.filter { $0.keyIndices.count > 1 }
    }
}

struct OryxLayout: Codable, Equatable {
    var hashId: String
    var title: String
    var geometry: String?
    var revision: OryxRevision
}

extension KeyedDecodingContainer {
    func lenient<T: Decodable>(_ type: T.Type, _ key: Key) -> T? {
        (try? decodeIfPresent(type, forKey: key)) ?? nil
    }
}

/// Which layout + revision to show. `revisionId` is a revision hash or "latest".
/// `geometry` is the Oryx geometry name ("voyager", "moonlander") when known.
struct LayoutRef: Equatable, Hashable, CustomStringConvertible {
    let hashId: String
    let revisionId: String
    var geometry: String?

    var isLatest: Bool { revisionId == "latest" }
    var description: String { "\(hashId)/\(revisionId)" }
    /// Persisted form, e.g. "voyager:Pm0KL/or7RDr".
    var storageString: String { geometry.map { "\($0):\(description)" } ?? description }

    init(hashId: String, revisionId: String = "latest", geometry: String? = nil) {
        self.hashId = hashId
        self.revisionId = revisionId
        self.geometry = geometry
    }

    static func == (a: LayoutRef, b: LayoutRef) -> Bool {
        a.hashId == b.hashId && a.revisionId == b.revisionId
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(hashId)
        hasher.combine(revisionId)
    }

    /// Oryx-built firmware reports "<layoutId>/<revisionId>" as its USB serial number.
    init?(serial: String, geometry: String? = nil) {
        let parts = serial.split(separator: "/").map(String.init)
        guard parts.count == 2, parts.allSatisfy(Self.isValidID) else { return nil }
        self.init(hashId: parts[0], revisionId: parts[1], geometry: geometry)
    }

    /// Accepts a configure.zsa.io link, "layoutId/revisionId", a bare layout id,
    /// or the persisted "geometry:layoutId/revisionId" form.
    init?(userInput: String) {
        var text = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        var geometry: String?
        var parts: [String]
        if let url = URL(string: text), let host = url.host, host.hasSuffix("zsa.io") {
            let comps = url.pathComponents // ["/", "voyager", "layouts", "Pm0KL", "latest", "0"]
            guard let i = comps.firstIndex(of: "layouts"), i + 1 < comps.count else { return nil }
            if i >= 1, comps[i - 1] != "/" { geometry = comps[i - 1] }
            parts = Array(comps[(i + 1)...].prefix(2))
        } else {
            if let colon = text.firstIndex(of: ":") {
                geometry = String(text[..<colon])
                text = String(text[text.index(after: colon)...])
            }
            parts = text.split(separator: "/").map(String.init)
        }
        guard (1...2).contains(parts.count), parts.allSatisfy(Self.isValidID) else { return nil }
        self.init(hashId: parts[0], revisionId: parts.count == 2 ? parts[1] : "latest", geometry: geometry)
    }

    private static func isValidID(_ s: String) -> Bool {
        !s.isEmpty && s.count <= 32 && s.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }
}
