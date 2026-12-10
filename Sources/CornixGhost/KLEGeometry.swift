import Foundation

/// A key placed by the KLE layout: top-left corner, size, rotation and rotation origin, in key units.
struct KLEKey: Equatable {
    let row: Int
    let col: Int
    let x: Double
    let y: Double
    let w: Double
    let h: Double
    let angle: Double
    let originX: Double
    let originY: Double

    /// Matrix rows 0–3 are the left half, rows 4–7 the right half.
    var isLeft: Bool { row < 4 }
}

enum KLEError: Error, Equatable {
    case malformed
}

/// Converts KLE keymap JSON into positioned keys following the KLE cursor rules.
enum KLEGeometry {
    static func keys(fromKLE data: Data) throws -> [KLEKey] {
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [Any] else {
            throw KLEError.malformed
        }
        var cursor = Cursor()
        var keys: [KLEKey] = []
        for rowItems in rows {
            guard let items = rowItems as? [Any] else { throw KLEError.malformed }
            for item in items {
                if let props = item as? [String: Any] {
                    cursor.apply(props)
                } else if let label = item as? String {
                    if let key = key(label: label, cursor: cursor) { keys.append(key) }
                    cursor.advanceAfterKey()
                } else {
                    throw KLEError.malformed
                }
            }
            cursor.nextRow()
        }
        return keys
    }

    /// Returns nil for labels that are not `row,col`, encoders (label index 9 = `e`) and
    /// non-default layout options (label index 3 = `option,choice` with choice ≠ 0).
    private static func key(label: String, cursor: Cursor) -> KLEKey? {
        let lines = label.split(separator: "\n", omittingEmptySubsequences: false)
        guard let position = lines.first?.split(separator: ","), position.count == 2,
              let row = Int(position[0]), let col = Int(position[1]) else { return nil }
        if lines.count > 9, lines[9] == "e" { return nil }
        if lines.count > 3, isNonDefaultOption(lines[3]) { return nil }
        return KLEKey(
            row: row, col: col,
            x: cursor.x, y: cursor.y, w: cursor.w, h: cursor.h,
            angle: cursor.angle, originX: cursor.rx, originY: cursor.ry
        )
    }

    private static func isNonDefaultOption(_ label: Substring) -> Bool {
        let parts = label.split(separator: ",")
        guard parts.count == 2, let choice = Int(parts[1]) else { return false }
        return choice != 0
    }

    private struct Cursor {
        var x = 0.0
        var y = 0.0
        var rx = 0.0
        var ry = 0.0
        var angle = 0.0
        var w = 1.0
        var h = 1.0

        /// Properties apply in KLE order: `r`, then `rx`/`ry` (which move the cursor to the origin), then `x`/`y`.
        /// `w`/`h` apply to the next key only.
        mutating func apply(_ props: [String: Any]) {
            if let value = number(props["r"]) { angle = value }
            if props["rx"] != nil || props["ry"] != nil {
                rx = number(props["rx"]) ?? rx
                ry = number(props["ry"]) ?? ry
                x = rx
                y = ry
            }
            x += number(props["x"]) ?? 0
            y += number(props["y"]) ?? 0
            w = number(props["w"]) ?? w
            h = number(props["h"]) ?? h
        }

        mutating func advanceAfterKey() {
            x += w
            w = 1
            h = 1
        }

        mutating func nextRow() {
            x = rx
            y += 1
        }

        private func number(_ value: Any?) -> Double? {
            (value as? NSNumber)?.doubleValue
        }
    }
}
