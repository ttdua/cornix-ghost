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
/// Equatable so a layer step only redraws keys whose resolved legend changed; a press redraws only the
/// `KeyGlowView` that observes this key's state.
struct KeyView: View, Equatable {
    let key: KLEKey
    let resolved: ResolvedKey
    let unit: CGFloat
    /// Top-left of the board in key units; keys are placed relative to it.
    var origin: CGPoint = .zero
    /// The live press state of this key's matrix position; nil draws no highlight.
    var pressState: KeyPressState?
    /// Glow clock source, compared by identity; KeyView never observes it.
    var model: GhostModel?
    var colorMode: KeyColorMode = .layerColors
    /// The layer shown on the board.
    var shownLayer = 0
    /// Board width in key units, for the rainbow hue.
    var boardWidth: Double = 1

    /// Written by hand: the press state and model are compared by identity; the press state's value is
    /// observed by `KeyGlowView`.
    static func == (lhs: KeyView, rhs: KeyView) -> Bool {
        lhs.key == rhs.key && lhs.resolved == rhs.resolved && lhs.unit == rhs.unit && lhs.origin == rhs.origin
            && lhs.pressState === rhs.pressState && lhs.model === rhs.model && lhs.colorMode == rhs.colorMode
            && lhs.shownLayer == rhs.shownLayer && lhs.boardWidth == rhs.boardWidth
    }

    /// Colour of a lit key: a held layer key shows its target's colour in both modes; otherwise the shown
    /// layer's colour, or the rainbow hue of the key's position.
    private var glowColor: Color {
        if resolved.tintLayer != nil || colorMode == .layerColors {
            let layer = KeyGlowColor.layer(held: resolved.tintLayer, shown: shownLayer)
            return layer == 0 ? Color(white: 0.92) : LayerPalette.color(for: layer)
        }
        let hue = KeyGlowColor.hue(centerX: key.x + key.w / 2 - origin.x, boardWidth: boardWidth)
        return Color(hue: hue, saturation: 0.75, brightness: 1)
    }

    /// Explicit lines are kept; a single token never wraps, so it scales down instead.
    static func lineLimit(for legend: String) -> Int {
        min(max(legend.split(separator: "\n", omittingEmptySubsequences: false).count, 1), 3)
    }

    @ViewBuilder private var face: some View {
        switch resolved.face {
        case .icon(let icon):
            Image(systemName: KeyIconSymbol.name(for: icon))
                .font(.system(size: unit * 0.28, weight: .medium))
                .foregroundColor(.white)
        case .text(let text):
            Text(text)
                .font(.system(size: unit * (resolved.isFallback ? 0.17 : 0.26), weight: .medium, design: .rounded))
                .foregroundColor(resolved.isFallback ? .white.opacity(0.55) : .white)
                .multilineTextAlignment(.center)
                .lineLimit(Self.lineLimit(for: text))
                .minimumScaleFactor(0.5)
        }
    }

    var body: some View {
        let layer = resolved.dimmed ? nil : (resolved.tintLayer ?? resolved.ownLayer)
        let tint = layer.map(LayerPalette.color(for:))
        let radius = unit * 0.12
        let inset = unit * 0.04
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color(white: 0.09).opacity(resolved.dimmed ? 0.7 : 0.9))
            if let tint {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(tint.opacity(0.28))
            }
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(tint?.opacity(0.85) ?? .white.opacity(resolved.dimmed ? 0.08 : 0.18), lineWidth: 1)
            if let pressState, let model {
                KeyGlowView(state: pressState, model: model, color: glowColor, unit: unit, radius: radius)
            }
            VStack(spacing: 0) {
                face
                if let caption = resolved.caption {
                    Text(caption)
                        .font(.system(size: unit * 0.15, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .minimumScaleFactor(0.5)
                }
            }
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
    /// One per key, in the order of `keys`; empty draws no highlights.
    let pressStates: [KeyPressState]
    let bounds: KeyBounds
    let unit: CGFloat
    let model: GhostModel
    let colorMode: KeyColorMode
    let shownLayer: Int

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(keys.indices, id: \.self) { i in
                KeyView(key: keys[i], resolved: resolved[i], unit: unit,
                        origin: CGPoint(x: bounds.minX, y: bounds.minY),
                        pressState: pressStates.indices.contains(i) ? pressStates[i] : nil,
                        model: model, colorMode: colorMode, shownLayer: shownLayer, boardWidth: bounds.width)
                    .equatable()
            }
        }
        .frame(width: bounds.width * unit, height: bounds.height * unit, alignment: .topLeading)
    }
}
