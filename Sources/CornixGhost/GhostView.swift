import SwiftUI

/// Size of the ghost panel: the keyboard's geometry, or a fixed placeholder canvas without a layout.
struct GhostMetrics {
    /// Placeholder canvas in key units.
    static let canvasWidth: CGFloat = 14
    static let canvasHeight: CGFloat = 5

    let unit: CGFloat

    private let bounds: KeyBounds?

    init(scale: Double, bounds: KeyBounds?) {
        unit = (34 * CGFloat(scale)).rounded()
        self.bounds = bounds
    }

    var padding: CGFloat { max(6, (unit * 0.3).rounded()) }
    var boardSize: CGSize {
        guard let bounds else {
            return CGSize(width: Self.canvasWidth * unit, height: Self.canvasHeight * unit)
        }
        return CGSize(width: bounds.width * unit, height: bounds.height * unit)
    }
    var contentSize: CGSize {
        CGSize(width: boardSize.width + padding * 2, height: boardSize.height + padding * 2)
    }
}

/// The ghost: the key board with the layer badge centred on it; no panel behind it.
struct GhostView: View {
    @ObservedObject var model: GhostModel
    @ObservedObject var settings: Settings
    let unlock: UnlockPromptState

    /// The HUD replaces the panel, except while peeking: holding the hotkey shows the panel.
    static func showsHUD(model: GhostModel, settings: Settings) -> Bool {
        settings.displayMode == .hud && !model.isPeeking
    }

    /// The window size for what is shown right now.
    static func contentSize(model: GhostModel, settings: Settings) -> CGSize {
        if showsHUD(model: model, settings: settings) {
            return HUDMetrics(scale: settings.scale).contentSize
        }
        return GhostMetrics(scale: settings.scale, bounds: model.keyBounds).contentSize
    }

    private var overlayOpacity: Double {
        OverlayOpacity.value(setting: settings.opacity, hovered: model.isPointerOver,
                             editing: model.isEditing, peeking: model.isPeeking)
    }

    var body: some View {
        if Self.showsHUD(model: model, settings: settings) {
            HUDView(model: model, settings: settings, unlock: unlock)
                .opacity(overlayOpacity)
                .animation(.easeOut(duration: OverlayOpacity.fadeDuration), value: overlayOpacity)
        } else {
            panel
        }
    }

    private var panel: some View {
        let m = GhostMetrics(scale: settings.scale, bounds: model.keyBounds)
        let radius = m.unit * 0.4
        return panelContent(unit: m.unit)
            .frame(width: m.boardSize.width, height: m.boardSize.height)
            .padding(m.padding)
            .background(EditChrome(isEditing: model.isEditing, radius: radius))
            .opacity(overlayOpacity)
            .animation(.easeOut(duration: OverlayOpacity.fadeDuration), value: overlayOpacity)
            .frame(width: m.contentSize.width, height: m.contentSize.height, alignment: .topLeading)
    }
}

/// The cached keys with the badge in the gap between the halves, or the badge alone without a layout.
private extension GhostView {
    @ViewBuilder
    func panelContent(unit: CGFloat) -> some View {
        if let bounds = model.keyBounds {
            ZStack(alignment: .topLeading) {
                KeyBoardView(keys: model.keys, resolved: model.resolvedKeys, pressStates: model.keyPressStates,
                             bounds: bounds, unit: unit, model: model,
                             glow: GlowStyle(colorMode: settings.keyColorMode, shownLayer: model.layerIndex,
                                             boardWidth: bounds.width),
                             settings: settings)
                LayerBadge(model: model, unlock: unlock, unit: unit, compact: true)
                    .frame(width: model.centreGap * unit, height: unit * 2)
                    .overlay(alignment: .bottom) { pausedPill(unit: unit) }
                    .offset(x: (model.centreGapMinX - bounds.minX) * unit, y: 0)
            }
        } else {
            VStack(spacing: unit * 0.15) {
                LayerBadge(model: model, unlock: unlock, unit: unit, compact: false)
                pausedBadge(unit: unit, size: 0.3)
                if GhostVisibility.showsPlaceholder(layout: model.layout, connection: model.connection) {
                    Text(GhostVisibility.placeholderText)
                        .font(.system(size: max(unit * 0.3, 10), weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .lineLimit(2)
                        .padding(.horizontal, unit * 0.3)
                }
            }
        }
    }
}

/// The paused badge. Empty unless the connection is paused.
private extension GhostView {
    /// Keys branch: one line on a dark capsule, not fitted to the gap, so it may overflow onto neighbouring keys.
    @ViewBuilder
    func pausedPill(unit: CGFloat) -> some View {
        if let badge = GhostVisibility.pausedBadgeText(model.connection) {
            Text(badge)
                .font(.system(size: max(unit * 0.2, 9), weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.9))
                .fixedSize()
                .padding(.horizontal, unit * 0.1)
                .padding(.vertical, unit * 0.03)
                .background(Capsule().fill(Color.black.opacity(0.6)))
        }
    }

    /// Placeholder branch: wraps within the canvas width.
    @ViewBuilder
    func pausedBadge(unit: CGFloat, size: CGFloat) -> some View {
        if let badge = GhostVisibility.pausedBadgeText(model.connection) {
            Text(badge)
                .font(.system(size: max(unit * size, 9), weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
                .lineLimit(2)
        }
    }
}

/// The layer name, centred on the panel; the unlock hint while the flow runs; while editing, the drag and resize hints.
/// The compact form (keys shown) has no layer name: the legends and tints already tell the layer apart.
struct LayerBadge: View {
    @ObservedObject var model: GhostModel
    let unlock: UnlockPromptState
    let unit: CGFloat
    /// Small label in the gap between the halves, instead of the large centred name.
    let compact: Bool

    var body: some View {
        if model.isEditing {
            Text(compact ? "Drag · resize\nDouble-click\nto lock" : "Drag to move\nCorner or scroll to resize\nDouble-click to lock")
                .font(.system(size: unit * (compact ? 0.2 : 0.22), weight: .medium, design: .rounded))
                .minimumScaleFactor(0.4)
                .multilineTextAlignment(.center)
                .foregroundColor(.white.opacity(0.9))
        } else if !compact {
            let size = unit * 0.36
            UnlockHintOr(state: unlock, layout: { model.layout }, fontSize: size) {
                Text(model.layerName)
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.4)
            }
            .padding(unit * 0.2)
        } else {
            // Keys shown: no layer name, but the unlock hint still appears in the gap while the flow runs.
            UnlockHintOr(state: unlock, layout: { model.layout }, fontSize: unit * 0.26 * 1.45) { EmptyView() }
                .padding(unit * 0.05)
        }
    }
}
