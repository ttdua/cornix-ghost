import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// The Voyager Ghost mark: a little ghost whose eyes are two key caps.
/// One definition is used for the app icon, the menu-bar glyph and the PNGs in Resources/.
struct GhostShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        var path = Path()
        // Dome (two quarter circles), straight sides, three scallops at the bottom.
        path.move(to: p(0.18, 0.42))
        path.addCurve(to: p(0.5, 0.10), control1: p(0.18, 0.243), control2: p(0.323, 0.10))
        path.addCurve(to: p(0.82, 0.42), control1: p(0.677, 0.10), control2: p(0.82, 0.243))
        path.addLine(to: p(0.82, 0.86))
        path.addQuadCurve(to: p(0.6067, 0.86), control: p(0.7133, 0.99))
        path.addQuadCurve(to: p(0.3933, 0.86), control: p(0.5, 0.99))
        path.addQuadCurve(to: p(0.18, 0.86), control: p(0.2867, 0.99))
        path.closeSubpath()
        return path
    }

    /// Key-cap eyes, in the same unit space as the body.
    static func eyeRects(in r: CGRect) -> [CGRect] {
        let size = 0.13 * r.width
        return [0.385, 0.615].map { x in
            CGRect(x: r.minX + x * r.width - size / 2, y: r.minY + 0.44 * r.height - size / 2, width: size, height: size)
        }
    }
}

/// Monochrome glyph for the menu bar: ghost body with the eyes cut out.
struct GhostGlyph: Shape {
    func path(in r: CGRect) -> Path {
        var path = GhostShape().path(in: r)
        for eye in GhostShape.eyeRects(in: r) {
            path.addRoundedRect(in: eye, cornerSize: CGSize(width: eye.width * 0.28, height: eye.width * 0.28))
        }
        return path
    }
}

/// 1024×1024 app icon on Apple's macOS icon grid (824 pt squircle, 100 pt margin).
struct AppIconView: View {
    private let squircle = RoundedRectangle(cornerRadius: 185, style: .continuous)

    var body: some View {
        ZStack {
            squircle
                .fill(LinearGradient(colors: [Color(red: 0.17, green: 0.18, blue: 0.43), Color(red: 0.04, green: 0.29, blue: 0.34)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RadialGradient(colors: [Color(red: 0.62, green: 0.4, blue: 1).opacity(0.55), .clear],
                                   center: UnitPoint(x: 0.82, y: 0.12), startRadius: 0, endRadius: 520)
                        .clipShape(squircle)
                )
                .overlay(SplitKeyboardPattern().clipShape(squircle))
                .overlay(squircle.strokeBorder(Color.white.opacity(0.12), lineWidth: 3))
                .frame(width: 824, height: 824)
                .shadow(color: .black.opacity(0.35), radius: 18, y: 10)

            GhostMark()
                .frame(width: 640, height: 640)
                .offset(y: -6)
        }
        .frame(width: 1024, height: 1024)
    }
}

/// Faint split-keyboard key grid the ghost floats over (and shows through).
private struct SplitKeyboardPattern: View {
    private let glows: [Int: Color] = [
        5: Color(red: 0.18, green: 1, blue: 0), 6: Color(red: 0.18, green: 1, blue: 0),
        9: Color(red: 1, green: 0.85, blue: 0.1), 18: Color(red: 0.04, green: 0.67, blue: 0.88),
        21: Color(red: 0.18, green: 1, blue: 0), 26: Color(red: 1, green: 0.25, blue: 0.3),
    ]

    var body: some View {
        Canvas { context, size in
            let key: CGFloat = 70, gap: CGFloat = 16, cols = 4, rows = 4
            let half = CGFloat(cols) * (key + gap) - gap
            let split: CGFloat = 96
            let originX = (size.width - (half * 2 + split)) / 2
            let originY: CGFloat = 330
            var n = 0
            for side in 0..<2 {
                for row in 0..<rows {
                    for col in 0..<cols {
                        let stagger: CGFloat = [16, 0, 8, 22][side == 0 ? col : cols - 1 - col]
                        let x = originX + CGFloat(side) * (half + split) + CGFloat(col) * (key + gap)
                        let y = originY + CGFloat(row) * (key + gap) + stagger
                        let rect = CGRect(x: x, y: y, width: key, height: key)
                        let path = Path(roundedRect: rect, cornerRadius: 16, style: .continuous)
                        if let glow = glows[n] {
                            context.fill(path, with: .color(glow.opacity(0.32)))
                            context.stroke(path, with: .color(glow.opacity(0.7)), lineWidth: 3)
                        } else {
                            context.fill(path, with: .color(.black.opacity(0.22)))
                            context.stroke(path, with: .color(.white.opacity(0.16)), lineWidth: 2.5)
                        }
                        n += 1
                    }
                }
            }
        }
    }
}

/// The colored ghost: translucent body, glowing key-cap eyes, a smile of LED keys.
struct GhostMark: View {
    var body: some View {
        GeometryReader { geo in
            let r = CGRect(origin: .zero, size: geo.size)
            let w = r.width
            ZStack {
                GhostShape()
                    .fill(LinearGradient(colors: [.white.opacity(0.92), Color(red: 0.84, green: 0.86, blue: 1).opacity(0.7)],
                                         startPoint: .top, endPoint: .bottom))
                    .shadow(color: .white.opacity(0.55), radius: w * 0.05)
                GhostShape()
                    .stroke(Color.white, lineWidth: w * 0.012)

                ForEach(Array(GhostShape.eyeRects(in: r).enumerated()), id: \.offset) { _, eye in
                    let cap = RoundedRectangle(cornerRadius: eye.width * 0.26, style: .continuous)
                    cap.fill(Color(red: 0.08, green: 0.09, blue: 0.22))
                        .overlay(cap.strokeBorder(Color(red: 0.36, green: 0.88, blue: 1), lineWidth: w * 0.012))
                        .shadow(color: Color(red: 0.36, green: 0.88, blue: 1).opacity(0.9), radius: w * 0.025)
                        .frame(width: eye.width, height: eye.height)
                        .position(x: eye.midX, y: eye.midY)
                }

                let smile: [(CGFloat, CGFloat, Color)] = [
                    (0.405, 0.605, Color(red: 0.18, green: 1, blue: 0)),
                    (0.468, 0.625, Color(red: 1, green: 0.9, blue: 0.1)),
                    (0.532, 0.625, Color(red: 1, green: 0.3, blue: 0.3)),
                    (0.595, 0.605, Color(red: 0.04, green: 0.67, blue: 0.88)),
                ]
                ForEach(Array(smile.enumerated()), id: \.offset) { _, key in
                    RoundedRectangle(cornerRadius: w * 0.012, style: .continuous)
                        .fill(key.2)
                        .shadow(color: key.2.opacity(0.9), radius: w * 0.015)
                        .frame(width: w * 0.052, height: w * 0.052)
                        .position(x: key.0 * w, y: key.1 * r.height)
                }
            }
        }
    }
}

// MARK: - Rendering

struct IconRenderError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum IconRenderer {
    /// Template image for the status item, drawn from `GhostGlyph`.
    static func menuBarImage(pointSize: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: pointSize, height: pointSize), flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let path = GhostGlyph().path(in: rect.insetBy(dx: rect.width * 0.02, dy: rect.height * 0.02))
            context.addPath(path.cgPath)
            context.setFillColor(NSColor.black.cgColor)
            context.fillPath(using: .evenOdd)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = AppInfo.name
        return image
    }

    /// `--render-icon <dir>`: AppIcon-1024.png and MenuBarIcon-<n>.png.
    @MainActor
    static func render(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let app = ImageRenderer(content: AppIconView())
        app.scale = 1
        try write(app.cgImage, to: directory.appendingPathComponent("AppIcon-1024.png"))

        for size in [18, 36, 64, 256] {
            let glyph = ImageRenderer(content: GhostGlyph().fill(Color.black, style: FillStyle(eoFill: true))
                .frame(width: CGFloat(size), height: CGFloat(size)))
            glyph.scale = 1
            try write(glyph.cgImage, to: directory.appendingPathComponent("MenuBarIcon-\(size).png"))
        }
        // The exact image the status item uses at runtime (sanity check for the NSImage path).
        let runtime = menuBarImage(pointSize: 64)
        var rect = CGRect(x: 0, y: 0, width: 64, height: 64)
        try write(runtime.cgImage(forProposedRect: &rect, context: nil, hints: nil),
                  to: directory.appendingPathComponent("MenuBarIcon-runtime.png"))
        print("wrote icons to \(directory.path)")
    }

    static func write(_ image: CGImage?, to url: URL) throws {
        guard let image,
              let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw IconRenderError(message: "Could not render \(url.lastPathComponent)")
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { throw IconRenderError(message: "Could not write \(url.path)") }
    }
}
