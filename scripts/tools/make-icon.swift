// Generates Packaging/Resources/AppIcon.icns: BIP's speech bubble (as `BubbleShape`) with a heartbeat line (as `PulseShape`), on a diagonal DF-blue
// tile.
// Usage: swift scripts/tools/make-icon.swift   (run once; bundle.sh copies the result into the app)
import AppKit

func rgb(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func draw(size s: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(s), pixelsHigh: Int(s), bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current!.imageInterpolation = .high
    let ctx = NSGraphicsContext.current!.cgContext
    let rect = CGRect(x: 0, y: 0, width: s, height: s).insetBy(dx: s * 0.1, dy: s * 0.1)  // Apple's grid: 824 of 1024
    let radius = rect.width * 0.2237

    // Tile: DF blue on a diagonal, light top-left to deep bottom-right, with the usual soft drop shadow.
    let tile = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.01), blur: s * 0.025, color: NSColor.black.withAlphaComponent(0.3).cgColor)
    rgb(0x0099CC).setFill(); tile.fill()
    ctx.restoreGState()
    ctx.saveGState()
    tile.addClip()
    NSGradient(colors: [rgb(0x6AD6F7), rgb(0x0FA8DE), rgb(0x0079B3)], atLocations: [0, 0.5, 1], colorSpace: .deviceRGB)!
        .draw(in: rect, angle: -55)
    // A faint sheen across the top half, and a hairline inner edge.
    NSGradient(colors: [NSColor.white.withAlphaComponent(0.18), NSColor.white.withAlphaComponent(0)])!
        .draw(in: CGRect(x: rect.minX, y: rect.midY, width: rect.width, height: rect.height / 2), angle: -90)
    ctx.restoreGState()
    let edge = NSBezierPath(roundedRect: rect.insetBy(dx: s * 0.002, dy: s * 0.002), xRadius: radius, yRadius: radius)
    edge.lineWidth = max(s * 0.004, 0.5)
    NSColor.white.withAlphaComponent(0.22).setStroke(); edge.stroke()

    // The speech bubble in white with a blue pulse. A 100×100 box, top-left origin, the same as `BubbleShape`.
    let side = rect.width * 0.64
    let origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: origin.x + x / 100 * side, y: origin.y + (100 - y - h) / 100 * side, width: w / 100 * side, height: h / 100 * side)
    }
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { box(x, y, 0, 0).origin }
    let bubble = NSBezierPath(roundedRect: box(2, 4, 96, 78), xRadius: side * 0.2, yRadius: side * 0.2)
    let tail = NSBezierPath()
    tail.move(to: point(37, 81))
    tail.line(to: point(50, 96))
    tail.line(to: point(63, 81))
    tail.close()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.03, color: rgb(0x00395A, 0.35).cgColor)
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    NSColor.white.setFill()
    bubble.fill()
    tail.fill()
    ctx.endTransparencyLayer()
    ctx.restoreGState()
    // The pulse in blue, on the bubble's body: `PulseShape`'s 90×90 box, moved up like in the splash.
    let points: [(CGFloat, CGFloat)] = [(11, 48), (29, 48), (37, 26), (49, 70), (58, 38), (64, 48), (79, 48)]
    let line = NSBezierPath()
    for (index, p) in points.enumerated() {
        let spot = point(p.0 / 90 * 100, p.1 / 90 * 100 - 10)
        if index == 0 { line.move(to: spot) } else { line.line(to: spot) }
    }
    line.lineWidth = side / 13
    line.lineCapStyle = .round
    line.lineJoinStyle = .round
    rgb(0x0A8FC4).setStroke()
    line.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let fm = FileManager.default
let iconset = "Packaging/Resources/AppIcon.iconset"
try? fm.removeItem(atPath: iconset)
try fm.createDirectory(atPath: iconset, withIntermediateDirectories: true)
let sizes: [(String, CGFloat)] = [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
                                  ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)]
for (name, size) in sizes {
    let data = draw(size: size).representation(using: .png, properties: [:])!
    try data.write(to: URL(fileURLWithPath: "\(iconset)/icon_\(name).png"))
}
let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", iconset, "-o", "Packaging/Resources/AppIcon.icns"]
try task.run(); task.waitUntilExit()
try? fm.removeItem(atPath: iconset)
print(task.terminationStatus == 0 ? "Packaging/Resources/AppIcon.icns" : "iconutil failed")
