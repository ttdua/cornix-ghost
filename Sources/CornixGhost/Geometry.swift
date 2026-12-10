import CoreGraphics

/// One physical key. `index` is the Oryx key index (the order of `keys` in an Oryx layer).
/// `row`/`col` are the firmware matrix position reported in raw-HID key events.
/// Positions and sizes are in key units.
struct KeyGeometry: Identifiable {
    let index: Int
    let x: CGFloat
    let y: CGFloat
    var w: CGFloat = 1
    var h: CGFloat = 1
    let row: Int
    let col: Int

    var id: Int { index }
}

/// Physical layout of a ZSA keyboard, taken from zsa/qmk_firmware `keyboard.json` and mapped
/// to the Oryx key order.
struct KeyboardGeometry {
    /// Oryx geometry name ("voyager", "moonlander"), also used in GraphQL queries.
    let id: String
    let name: String
    let keys: [KeyGeometry]
    /// Index of the first right-half key (Oryx lists the left half first).
    let rightHalfStart: Int
    /// Pulls the right half towards the left one so the overlay stays compact.
    let splitTighten: CGFloat
    /// Empty area between the halves (in display units) used for the layer badge.
    let centerGap: CGRect
    /// Where the Navigator trackball widget sits (display units), per side.
    let trackballLeft: CGPoint
    let trackballRight: CGPoint
    let trackballRadius: CGFloat

    let width: CGFloat
    let height: CGFloat
    private let indexByMatrix: [Int: Int]

    init(id: String, name: String, keys: [KeyGeometry], rightHalfStart: Int, splitTighten: CGFloat,
         centerGap: CGRect, trackballLeft: CGPoint, trackballRight: CGPoint, trackballRadius: CGFloat = 0.62) {
        self.id = id
        self.name = name
        self.keys = keys
        self.rightHalfStart = rightHalfStart
        self.splitTighten = splitTighten
        self.centerGap = centerGap
        self.trackballLeft = trackballLeft
        self.trackballRight = trackballRight
        self.trackballRadius = trackballRadius
        width = (keys.map { $0.index >= rightHalfStart ? $0.x - splitTighten + $0.w : $0.x + $0.w }.max() ?? 3)
        height = max(keys.map { $0.y + $0.h }.max() ?? 1.6, centerGap.maxY)
        indexByMatrix = Dictionary(uniqueKeysWithValues: keys.map { ($0.row * 32 + $0.col, $0.index) })
    }

    /// The Navigator widget in the middle: the lower part of the centre gap, under the layer badge.
    var trackballMiddle: CGPoint {
        CGPoint(x: centerGap.midX, y: centerGap.maxY - trackballRadius - 0.3)
    }

    func trackballAnchor(_ side: TrackballSide) -> CGPoint {
        switch side {
        case .left: return trackballLeft
        case .middle: return trackballMiddle
        case .right: return trackballRight
        }
    }

    var keyCount: Int { keys.count }
    var isBadgeOnly: Bool { keys.isEmpty }

    func index(row: Int, col: Int) -> Int? {
        indexByMatrix[row * 32 + col]
    }

    func key(_ index: Int) -> KeyGeometry? {
        keys.indices.contains(index) && keys[index].index == index ? keys[index] : keys.first { $0.index == index }
    }

    func displayX(_ key: KeyGeometry) -> CGFloat {
        key.index >= rightHalfStart ? key.x - splitTighten : key.x
    }

    /// Key frame in display units.
    func frame(_ key: KeyGeometry) -> CGRect {
        CGRect(x: displayX(key), y: key.y, width: key.w, height: key.h)
    }

    func center(_ key: KeyGeometry) -> CGPoint {
        let f = frame(key)
        return CGPoint(x: f.midX, y: f.midY)
    }

    // MARK: Lookup

    static let all: [KeyboardGeometry] = [.voyager, .moonlander]

    /// Picks a geometry from an Oryx geometry name or a USB product name.
    static func matching(_ name: String?) -> KeyboardGeometry? {
        guard let name = name?.lowercased() else { return nil }
        if name.contains("moonlander") { return .moonlander }
        if name.contains("voyager") { return .voyager }
        return nil
    }

    /// Fallback for boards without a known geometry: just the layer badge.
    static func badgeOnly(name: String) -> KeyboardGeometry {
        KeyboardGeometry(id: name, name: name, keys: [], rightHalfStart: 0, splitTighten: 0,
                         centerGap: CGRect(x: 0, y: 0, width: 3, height: 1.6),
                         trackballLeft: .zero, trackballRight: .zero)
    }

    // MARK: Voyager (52 keys)

    static let voyager = KeyboardGeometry(
        id: "voyager",
        name: "Voyager",
        keys: [
            // Left half
            .init(index: 0, x: 0, y: 0.5, row: 0, col: 1),
            .init(index: 1, x: 1, y: 0.5, row: 0, col: 2),
            .init(index: 2, x: 2, y: 0.25, row: 0, col: 3),
            .init(index: 3, x: 3, y: 0, row: 0, col: 4),
            .init(index: 4, x: 4, y: 0.25, row: 0, col: 5),
            .init(index: 5, x: 5, y: 0.5, row: 0, col: 6),
            .init(index: 6, x: 0, y: 1.5, row: 1, col: 1),
            .init(index: 7, x: 1, y: 1.5, row: 1, col: 2),
            .init(index: 8, x: 2, y: 1.25, row: 1, col: 3),
            .init(index: 9, x: 3, y: 1, row: 1, col: 4),
            .init(index: 10, x: 4, y: 1.25, row: 1, col: 5),
            .init(index: 11, x: 5, y: 1.5, row: 1, col: 6),
            .init(index: 12, x: 0, y: 2.5, row: 2, col: 1),
            .init(index: 13, x: 1, y: 2.5, row: 2, col: 2),
            .init(index: 14, x: 2, y: 2.25, row: 2, col: 3),
            .init(index: 15, x: 3, y: 2, row: 2, col: 4),
            .init(index: 16, x: 4, y: 2.25, row: 2, col: 5),
            .init(index: 17, x: 5, y: 2.5, row: 2, col: 6),
            .init(index: 18, x: 0, y: 3.5, row: 3, col: 1),
            .init(index: 19, x: 1, y: 3.5, row: 3, col: 2),
            .init(index: 20, x: 2, y: 3.25, row: 3, col: 3),
            .init(index: 21, x: 3, y: 3, row: 3, col: 4),
            .init(index: 22, x: 4, y: 3.25, row: 3, col: 5),
            .init(index: 23, x: 5, y: 3.5, row: 4, col: 4),
            .init(index: 24, x: 5, y: 4.5, row: 5, col: 0),
            .init(index: 25, x: 6, y: 4.75, row: 5, col: 1),
            // Right half
            .init(index: 26, x: 10, y: 0.5, row: 6, col: 0),
            .init(index: 27, x: 11, y: 0.25, row: 6, col: 1),
            .init(index: 28, x: 12, y: 0, row: 6, col: 2),
            .init(index: 29, x: 13, y: 0.25, row: 6, col: 3),
            .init(index: 30, x: 14, y: 0.5, row: 6, col: 4),
            .init(index: 31, x: 15, y: 0.5, row: 6, col: 5),
            .init(index: 32, x: 10, y: 1.5, row: 7, col: 0),
            .init(index: 33, x: 11, y: 1.25, row: 7, col: 1),
            .init(index: 34, x: 12, y: 1, row: 7, col: 2),
            .init(index: 35, x: 13, y: 1.25, row: 7, col: 3),
            .init(index: 36, x: 14, y: 1.5, row: 7, col: 4),
            .init(index: 37, x: 15, y: 1.5, row: 7, col: 5),
            .init(index: 38, x: 10, y: 2.5, row: 8, col: 0),
            .init(index: 39, x: 11, y: 2.25, row: 8, col: 1),
            .init(index: 40, x: 12, y: 2, row: 8, col: 2),
            .init(index: 41, x: 13, y: 2.25, row: 8, col: 3),
            .init(index: 42, x: 14, y: 2.5, row: 8, col: 4),
            .init(index: 43, x: 15, y: 2.5, row: 8, col: 5),
            .init(index: 44, x: 10, y: 3.5, row: 10, col: 2),
            .init(index: 45, x: 11, y: 3.25, row: 9, col: 1),
            .init(index: 46, x: 12, y: 3, row: 9, col: 2),
            .init(index: 47, x: 13, y: 3.25, row: 9, col: 3),
            .init(index: 48, x: 14, y: 3.5, row: 9, col: 4),
            .init(index: 49, x: 15, y: 3.5, row: 9, col: 5),
            .init(index: 50, x: 9, y: 4.75, row: 11, col: 5),
            .init(index: 51, x: 10, y: 4.5, row: 11, col: 6),
        ],
        rightHalfStart: 26,
        splitTighten: 1,
        centerGap: CGRect(x: 6.05, y: 0, width: 2.9, height: 4.3),
        trackballLeft: CGPoint(x: 2.6, y: 5.12),
        trackballRight: CGPoint(x: 12.4, y: 5.12)
    )

    // MARK: Moonlander (72 keys)

    static let moonlander = KeyboardGeometry(
        id: "moonlander",
        name: "Moonlander",
        keys: [
            // Left half
            .init(index: 0, x: 0, y: 0.375, row: 0, col: 0),
            .init(index: 1, x: 1, y: 0.375, row: 0, col: 1),
            .init(index: 2, x: 2, y: 0.125, row: 0, col: 2),
            .init(index: 3, x: 3, y: 0, row: 0, col: 3),
            .init(index: 4, x: 4, y: 0.125, row: 0, col: 4),
            .init(index: 5, x: 5, y: 0.25, row: 0, col: 5),
            .init(index: 6, x: 6, y: 0.25, row: 0, col: 6),
            .init(index: 7, x: 0, y: 1.375, row: 1, col: 0),
            .init(index: 8, x: 1, y: 1.375, row: 1, col: 1),
            .init(index: 9, x: 2, y: 1.125, row: 1, col: 2),
            .init(index: 10, x: 3, y: 1, row: 1, col: 3),
            .init(index: 11, x: 4, y: 1.125, row: 1, col: 4),
            .init(index: 12, x: 5, y: 1.25, row: 1, col: 5),
            .init(index: 13, x: 6, y: 1.25, row: 1, col: 6),
            .init(index: 14, x: 0, y: 2.375, row: 2, col: 0),
            .init(index: 15, x: 1, y: 2.375, row: 2, col: 1),
            .init(index: 16, x: 2, y: 2.125, row: 2, col: 2),
            .init(index: 17, x: 3, y: 2, row: 2, col: 3),
            .init(index: 18, x: 4, y: 2.125, row: 2, col: 4),
            .init(index: 19, x: 5, y: 2.25, row: 2, col: 5),
            .init(index: 20, x: 6, y: 2.25, row: 2, col: 6),
            .init(index: 21, x: 0, y: 3.375, row: 3, col: 0),
            .init(index: 22, x: 1, y: 3.375, row: 3, col: 1),
            .init(index: 23, x: 2, y: 3.125, row: 3, col: 2),
            .init(index: 24, x: 3, y: 3, row: 3, col: 3),
            .init(index: 25, x: 4, y: 3.125, row: 3, col: 4),
            .init(index: 26, x: 5, y: 3.25, row: 3, col: 5),
            .init(index: 27, x: 0, y: 4.375, row: 4, col: 0),
            .init(index: 28, x: 1, y: 4.375, row: 4, col: 1),
            .init(index: 29, x: 2, y: 4.125, row: 4, col: 2),
            .init(index: 30, x: 3, y: 4, row: 4, col: 3),
            .init(index: 31, x: 4, y: 4.125, row: 4, col: 4),
            .init(index: 32, x: 5, y: 4.5, w: 2, row: 5, col: 3),
            .init(index: 33, x: 5, y: 5.5, h: 1.5, row: 5, col: 0),
            .init(index: 34, x: 6, y: 5.5, h: 1.5, row: 5, col: 1),
            .init(index: 35, x: 7, y: 5.5, h: 1.5, row: 5, col: 2),
            // Right half
            .init(index: 36, x: 10, y: 0.25, row: 6, col: 0),
            .init(index: 37, x: 11, y: 0.25, row: 6, col: 1),
            .init(index: 38, x: 12, y: 0.125, row: 6, col: 2),
            .init(index: 39, x: 13, y: 0, row: 6, col: 3),
            .init(index: 40, x: 14, y: 0.125, row: 6, col: 4),
            .init(index: 41, x: 15, y: 0.375, row: 6, col: 5),
            .init(index: 42, x: 16, y: 0.375, row: 6, col: 6),
            .init(index: 43, x: 10, y: 1.25, row: 7, col: 0),
            .init(index: 44, x: 11, y: 1.25, row: 7, col: 1),
            .init(index: 45, x: 12, y: 1.125, row: 7, col: 2),
            .init(index: 46, x: 13, y: 1, row: 7, col: 3),
            .init(index: 47, x: 14, y: 1.125, row: 7, col: 4),
            .init(index: 48, x: 15, y: 1.375, row: 7, col: 5),
            .init(index: 49, x: 16, y: 1.375, row: 7, col: 6),
            .init(index: 50, x: 10, y: 2.25, row: 8, col: 0),
            .init(index: 51, x: 11, y: 2.25, row: 8, col: 1),
            .init(index: 52, x: 12, y: 2.125, row: 8, col: 2),
            .init(index: 53, x: 13, y: 2, row: 8, col: 3),
            .init(index: 54, x: 14, y: 2.125, row: 8, col: 4),
            .init(index: 55, x: 15, y: 2.375, row: 8, col: 5),
            .init(index: 56, x: 16, y: 2.375, row: 8, col: 6),
            .init(index: 57, x: 11, y: 3.25, row: 9, col: 1),
            .init(index: 58, x: 12, y: 3.125, row: 9, col: 2),
            .init(index: 59, x: 13, y: 3, row: 9, col: 3),
            .init(index: 60, x: 14, y: 3.125, row: 9, col: 4),
            .init(index: 61, x: 15, y: 3.375, row: 9, col: 5),
            .init(index: 62, x: 16, y: 3.375, row: 9, col: 6),
            .init(index: 63, x: 12, y: 4.125, row: 10, col: 2),
            .init(index: 64, x: 13, y: 4, row: 10, col: 3),
            .init(index: 65, x: 14, y: 4.125, row: 10, col: 4),
            .init(index: 66, x: 15, y: 4.375, row: 10, col: 5),
            .init(index: 67, x: 16, y: 4.375, row: 10, col: 6),
            .init(index: 68, x: 10, y: 4.5, w: 2, row: 11, col: 3),
            .init(index: 69, x: 9, y: 5.5, h: 1.5, row: 11, col: 4),
            .init(index: 70, x: 10, y: 5.5, h: 1.5, row: 11, col: 5),
            .init(index: 71, x: 11, y: 5.5, h: 1.5, row: 11, col: 6),
        ],
        rightHalfStart: 36,
        splitTighten: 0,
        centerGap: CGRect(x: 7.05, y: 0.15, width: 2.9, height: 4.25),
        trackballLeft: CGPoint(x: 2.0, y: 6.25),
        trackballRight: CGPoint(x: 15.0, y: 6.25)
    )
}
