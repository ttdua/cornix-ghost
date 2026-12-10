import SwiftUI

/// The picture behind the icons in the window of the Mac disk image: the app on one big key cap,
/// the Applications folder on another, and a row of LED keys pointing from one to the other.
///
/// Finder draws the two icons and their names on top of this, at the places that
/// `scripts/make-dmg-window.sh` records. Keep `appCenter`, `applicationsCenter` and `iconSize` equal
/// to the numbers there. The window shows the top 416 to 420 points; the rest is spare.
struct DiskImageBackground: View {
    static let size = CGSize(width: 660, height: 440)
    static let appCenter = CGPoint(x: 170, y: 200)
    static let applicationsCenter = CGPoint(x: 490, y: 200)
    static let iconSize: CGFloat = 128

    /// Finder writes the names in black in light mode and in white in dark mode, whatever is behind
    /// them. This grey is the one tone both can be read on (contrast above 4.5 to 1 either way).
    private static let namePlate = Color(red: 108 / 255, green: 116 / 255, blue: 142 / 255)

    private static let leds: [Color] = [
        Color(red: 0.18, green: 1, blue: 0), Color(red: 1, green: 0.9, blue: 0.1),
        Color(red: 1, green: 0.3, blue: 0.3), Color(red: 0.04, green: 0.67, blue: 0.88),
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.13, green: 0.14, blue: 0.36), Color(red: 0.03, green: 0.22, blue: 0.27)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color(red: 0.62, green: 0.4, blue: 1).opacity(0.45), .clear],
                           center: UnitPoint(x: 0.9, y: 0.0), startRadius: 0, endRadius: 380)
            Canvas { context, _ in
                Self.drawKeys(&context)
                Self.drawPad(&context, center: Self.appCenter)
                Self.drawPad(&context, center: Self.applicationsCenter)
                Self.drawArrow(&context)
                Self.drawText(&context)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }

    /// The key cap an icon sits on.
    private static func padRect(center: CGPoint) -> CGRect {
        CGRect(x: center.x - 94, y: center.y - iconSize / 2 - 20, width: 188, height: iconSize + 64)
    }

    /// The grey plate behind the name of an icon. Finder centers the name 83.5 points below the
    /// middle of a 128 point icon (13 point text).
    private static func namePlateRect(center: CGPoint) -> CGRect {
        CGRect(x: center.x - 76, y: center.y + iconSize / 2 + 19.5 - 13, width: 152, height: 26)
    }

    private static func drawPad(_ context: inout GraphicsContext, center: CGPoint) {
        let rect = padRect(center: center)
        let cap = Path(roundedRect: rect, cornerRadius: 30, style: .continuous)
        var glow = context
        glow.addFilter(.shadow(color: .white.opacity(0.22), radius: 18))
        glow.fill(cap, with: .color(Color(red: 0.1, green: 0.12, blue: 0.3).opacity(0.55)))
        context.fill(cap, with: .linearGradient(Gradient(colors: [.white.opacity(0.14), .white.opacity(0.04)]),
                                                startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                                endPoint: CGPoint(x: rect.midX, y: rect.maxY)))
        context.stroke(cap, with: .color(.white.opacity(0.32)), lineWidth: 1.5)

        context.fill(Path(roundedRect: namePlateRect(center: center), cornerRadius: 9, style: .continuous),
                     with: .color(namePlate))
    }

    /// Four LED keys and an arrow head, from the app to the Applications folder.
    private static func drawArrow(_ context: inout GraphicsContext) {
        let from = padRect(center: appCenter).maxX, to = padRect(center: applicationsCenter).minX
        let y = appCenter.y, key: CGFloat = 13
        let step = (to - from) / 6
        for (i, color) in leds.enumerated() {
            let rect = CGRect(x: from + step * CGFloat(i + 1) - key / 2, y: y - key / 2, width: key, height: key)
            var led = context
            led.addFilter(.shadow(color: color.opacity(0.9), radius: 6))
            led.fill(Path(roundedRect: rect, cornerRadius: 3.5, style: .continuous), with: .color(color))
        }
        let tip = from + step * 5 + 5
        var head = Path()
        head.move(to: CGPoint(x: tip - 9, y: y - 11))
        head.addLine(to: CGPoint(x: tip, y: y))
        head.addLine(to: CGPoint(x: tip - 9, y: y + 11))
        var arrow = context
        arrow.addFilter(.shadow(color: .white.opacity(0.7), radius: 5))
        arrow.stroke(head, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
    }

    private static func drawText(_ context: inout GraphicsContext) {
        context.draw(Text("Drag the ghost to Applications")
            .font(.system(size: 21, weight: .semibold, design: .rounded))
            .foregroundColor(.white.opacity(0.95)), at: CGPoint(x: size.width / 2, y: 54))
        context.draw(Text("It lives in the menu bar: look for the little ghost up there.")
            .font(.system(size: 12.5, weight: .medium, design: .rounded))
            .foregroundColor(Color(red: 0.78, green: 0.81, blue: 0.92).opacity(0.85)), at: CGPoint(x: size.width / 2, y: 372))
    }

    /// A faint field of keys, as on the app icon, fading out towards the pads, the arrow and the text.
    private static func drawKeys(_ context: inout GraphicsContext) {
        let key: CGFloat = 38, gap: CGFloat = 9
        let stagger: [CGFloat] = [10, 0, 5, 14, 5, 0, 10]
        let lit: [Int: Color] = [3: leds[3], 16: leds[0], 30: leds[1], 106: leds[2], 121: leds[0], 137: leds[3]]
        let keepOut = [
            padRect(center: appCenter).insetBy(dx: -6, dy: -6),
            padRect(center: applicationsCenter).insetBy(dx: -6, dy: -6),
            CGRect(x: 170, y: 40, width: 320, height: 28),
            CGRect(x: 150, y: 362, width: 360, height: 20),
            // Nothing between the pads: the arrow has that lane to itself.
            CGRect(x: 264, y: -100, width: 132, height: 700),
        ]
        var n = 0
        for column in 0..<15 {
            for row in -1..<10 {
                n += 1
                let rect = CGRect(x: -16 + CGFloat(column) * (key + gap),
                                  y: -6 + CGFloat(row) * (key + gap) + stagger[column % stagger.count],
                                  width: key, height: key)
                // Keys fade out towards the pads and the text, and are left out where they would touch them.
                let distance = keepOut.map { spacing(rect, $0) }.min() ?? 0
                let strength = min(distance / 80, 1)
                if strength <= 0 { continue }
                let path = Path(roundedRect: rect, cornerRadius: 9, style: .continuous)
                if let color = lit[n] {
                    context.fill(path, with: .color(color.opacity(0.2 * strength)))
                    context.stroke(path, with: .color(color.opacity(0.5 * strength)), lineWidth: 1.2)
                } else {
                    context.fill(path, with: .color(.black.opacity(0.16 * strength)))
                    context.stroke(path, with: .color(.white.opacity(0.09 * strength)), lineWidth: 1)
                }
            }
        }
    }

    /// The distance between two rectangles, 0 when they touch or overlap.
    private static func spacing(_ a: CGRect, _ b: CGRect) -> CGFloat {
        let dx = max(0, max(a.minX - b.maxX, b.minX - a.maxX))
        let dy = max(0, max(a.minY - b.maxY, b.minY - a.maxY))
        return (dx * dx + dy * dy).squareRoot()
    }
}

extension IconRenderer {
    /// `--render-dmg-background <dir>`: background.png and background@2x.png for the disk image.
    @MainActor
    static func renderDiskImageBackground(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for (scale, name) in [(1, "background.png"), (2, "background@2x.png")] {
            let renderer = ImageRenderer(content: DiskImageBackground())
            renderer.scale = CGFloat(scale)
            try write(renderer.cgImage, to: directory.appendingPathComponent(name))
        }
        print("wrote the disk image background to \(directory.path)")
    }
}
