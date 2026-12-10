import CoreGraphics
import Foundation

/// One of nine places on a screen: its corners, the middle of its edges, and its centre.
/// The same nine, with the same ids, as the Linux and Windows version (`Anchor` in
/// cross/crates/core/src/config.rs).
enum ScreenAnchor: String, CaseIterable {
    case topLeft = "top-left", top, topRight = "top-right"
    case left, center, right
    case bottomLeft = "bottom-left", bottom, bottomRight = "bottom-right"

    var title: String {
        switch self {
        case .topLeft: return "Top Left"
        case .top: return "Top"
        case .topRight: return "Top Right"
        case .left: return "Left"
        case .center: return "Centre"
        case .right: return "Right"
        case .bottomLeft: return "Bottom Left"
        case .bottom: return "Bottom"
        case .bottomRight: return "Bottom Right"
        }
    }

    /// -1 left, 0 centre, 1 right.
    var horizontal: Int {
        switch self {
        case .topLeft, .left, .bottomLeft: return -1
        case .top, .center, .bottom: return 0
        case .topRight, .right, .bottomRight: return 1
        }
    }

    /// -1 top, 0 centre, 1 bottom.
    var vertical: Int {
        switch self {
        case .topLeft, .top, .topRight: return -1
        case .left, .center, .right: return 0
        case .bottomLeft, .bottom, .bottomRight: return 1
        }
    }

    init(horizontal: Int, vertical: Int) {
        // Rows from the top, columns from the left, as in `allCases`.
        self = Self.allCases[(vertical + 1) * 3 + (horizontal + 1)]
    }
}

/// Where the ghost sits: an anchor and the distance from the edges it hangs from. It names no
/// screen and no coordinates, so the same placement works on whatever screen the ghost is shown on.
///
/// Areas and results are in top-left coordinates (y grows downwards), like the Linux and Windows
/// version; `shared/placement.json` pins the arithmetic down for both.
struct Placement: Equatable {
    var anchor: ScreenAnchor
    /// Distance from the anchored edges, in points. Ignored on a centred axis.
    var marginX: Double
    var marginY: Double

    /// Where the keyboard ghost sits until it is moved.
    static let ghostDefault = Placement(anchor: .bottom, marginX: 0, marginY: 40)
    /// Where the HUD sits until it is moved.
    static let hudDefault = Placement(anchor: .bottom, marginX: 0, marginY: 60)
    /// The distance from the screen edges that picking an anchor in the menu gives.
    static let menuMargin: Double = 40
    /// A ghost dragged this close to the middle of the screen is centred on that axis.
    static let centreSnap: Double = 12

    /// What picking an anchor in the menu gives.
    static func at(_ anchor: ScreenAnchor) -> Placement {
        Placement(anchor: anchor, marginX: menuMargin, marginY: menuMargin)
    }

    /// The anchor the menu shows as chosen: only when the ghost sits where the menu would put it.
    var menuAnchor: ScreenAnchor? {
        let x = anchor.horizontal == 0 || marginX == Self.menuMargin
        let y = anchor.vertical == 0 || marginY == Self.menuMargin
        return x && y ? anchor : nil
    }

    /// Top-left corner of a window of `size` inside `area`.
    func origin(in area: CGRect, size: CGSize) -> CGPoint {
        let x: CGFloat
        switch anchor.horizontal {
        case -1: x = area.minX + marginX
        case 0: x = area.minX + (area.width - size.width) / 2
        default: x = area.maxX - size.width - marginX
        }
        let y: CGFloat
        switch anchor.vertical {
        case -1: y = area.minY + marginY
        case 0: y = area.minY + (area.height - size.height) / 2
        default: y = area.maxY - size.height - marginY
        }
        return CGPoint(x: x.rounded(), y: y.rounded())
    }

    /// `origin`, moved as little as needed for the window to be inside the area: a margin that
    /// suits a large screen can be more than a small one has room for.
    func clampedOrigin(in area: CGRect, size: CGSize) -> CGPoint {
        let p = origin(in: area, size: size)
        return CGPoint(
            x: min(max(p.x, area.minX), max(area.minX, area.maxX - size.width)),
            y: min(max(p.y, area.minY), max(area.minY, area.maxY - size.height))
        )
    }

    /// The placement that puts a window exactly where `frame` is: hung from the edges it is
    /// nearest to, or centred on an axis when it is within `centreSnap` of the middle.
    static func nearest(to frame: CGRect, in area: CGRect) -> Placement {
        func axis(_ offset: CGFloat, _ low: CGFloat, _ high: CGFloat) -> (Int, Double) {
            if abs(offset) <= centreSnap { return (0, 0) }
            return offset < 0 ? (-1, Double(low.rounded())) : (1, Double(high.rounded()))
        }
        let (h, marginX) = axis(frame.midX - area.midX, frame.minX - area.minX, area.maxX - frame.maxX)
        let (v, marginY) = axis(frame.midY - area.midY, frame.minY - area.minY, area.maxY - frame.maxY)
        return Placement(anchor: ScreenAnchor(horizontal: h, vertical: v), marginX: marginX, marginY: marginY)
    }
}

/// Which of the connected screens the ghost goes on.
enum ScreenChoice {
    /// The preferred screen when it is connected; otherwise the main one, until it comes back.
    static func index(preferred: String?, connected: [String], main: Int = 0) -> Int {
        guard let preferred, let index = connected.firstIndex(of: preferred) else { return main }
        return index
    }
}
