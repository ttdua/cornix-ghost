import SwiftUI

/// Axis-aligned bounds of placed keys in key units, including the corners of rotated keys.
struct KeyBounds: Equatable {
    let minX: Double
    let minY: Double
    let maxX: Double
    let maxY: Double

    var width: Double { maxX - minX }
    var height: Double { maxY - minY }

    init(keys: [KLEKey]) {
        let corners = keys.flatMap(Self.corners)
        minX = corners.map(\.x).min() ?? 0
        minY = corners.map(\.y).min() ?? 0
        maxX = corners.map(\.x).max() ?? 0
        maxY = corners.map(\.y).max() ?? 0
    }

    /// The four corners after rotating about the key's origin (clockwise on screen, as in KLE).
    static func corners(of key: KLEKey) -> [(x: Double, y: Double)] {
        let radians = key.angle * .pi / 180
        let (s, c) = (sin(radians), cos(radians))
        return [(0.0, 0.0), (key.w, 0), (key.w, key.h), (0, key.h)].map { dx, dy in
            let px = key.x + dx - key.originX
            let py = key.y + dy - key.originY
            return (key.originX + px * c - py * s, key.originY + px * s + py * c)
        }
    }
}

/// One key: legend on a rounded cap, placed by rotating about the key's origin, then offsetting.
/// Equatable so a layer step only redraws keys whose resolved legend changed.
struct KeyView: View, Equatable {
    let key: KLEKey
    let resolved: ResolvedKey
    let unit: CGFloat
    /// Top-left of the board in key units; keys are placed relative to it.
    var origin: CGPoint = .zero

    /// Explicit lines are kept; a single token never wraps, so it scales down instead.
    static func lineLimit(for legend: String) -> Int {
        min(max(legend.split(separator: "\n", omittingEmptySubsequences: false).count, 1), 3)
    }

    var body: some View {
        let tint = resolved.tintLayer.map(LayerPalette.color(for:))
        let radius = unit * 0.12
        let inset = unit * 0.04
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill((tint ?? .white).opacity(tint == nil ? 0.12 : 0.35))
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder((tint ?? .white).opacity(tint == nil ? 0.25 : 0.8), lineWidth: 1)
            Text(resolved.legend)
                .font(.system(size: unit * 0.26, weight: .medium, design: .rounded))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(Self.lineLimit(for: resolved.legend))
                .minimumScaleFactor(0.5)
                .opacity(resolved.dimmed ? 0.4 : 1)
                .padding(unit * 0.05)
        }
        .frame(width: key.w * unit - inset * 2, height: key.h * unit - inset * 2)
        .frame(width: key.w * unit, height: key.h * unit)
        .rotationEffect(
            .degrees(key.angle),
            anchor: UnitPoint(
                x: key.w == 0 ? 0.5 : (key.originX - key.x) / key.w,
                y: key.h == 0 ? 0.5 : (key.originY - key.y) / key.h))
        .offset(x: (key.x - origin.x) * unit, y: (key.y - origin.y) * unit)
    }
}

/// All keys of the shown layer; each key view is skipped when its inputs are unchanged.
struct KeyBoardView: View {
    let keys: [KLEKey]
    let resolved: [ResolvedKey]
    let bounds: KeyBounds
    let unit: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(keys.indices, id: \.self) { i in
                KeyView(key: keys[i], resolved: resolved[i], unit: unit,
                        origin: CGPoint(x: bounds.minX, y: bounds.minY))
                    .equatable()
            }
        }
        .frame(width: bounds.width * unit, height: bounds.height * unit, alignment: .topLeading)
    }
}
