// The animated presentation at the top of the README, drawn from renders of the app in demo mode.
// Usage (from the repo root): swift scripts/tools/make-promo.swift <renders folder> <out.gif>
// The folder holds, straight from DR_ISLAND_SNAPSHOT (same panel size, not cropped): open.png (2 columns), closed.png,
// ciFailed.png, reviewRequested.png, approved.png, management.png, right-closed.png, right-open.png, bottom-open.png and the startup assistant's assistant-welcome.png
// and assistant-cards.png.
import AppKit
import ImageIO
import UniformTypeIdentifiers

let args = Array(CommandLine.arguments.dropFirst())
guard args.count == 2 else { fatalError("uso: make-promo <pasta de renders> <saida.gif>") }

let canvas = CGSize(width: 900, height: 600)
let fps = 20.0

func load(_ name: String) -> CGImage {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: "\(args[0])/\(name).png")),
          let image = NSBitmapImageRep(data: data)?.cgImage else { fatalError("falta \(name).png") }
    return image
}

/// The drawn pixels of a render, in its pixels from the top left.
func bounds(_ image: CGImage) -> CGRect {
    let rep = NSBitmapImageRep(cgImage: image)
    var (minX, minY, maxX, maxY) = (rep.pixelsWide, rep.pixelsHigh, -1, -1)
    for y in stride(from: 0, to: rep.pixelsHigh, by: 3) {
        for x in stride(from: 0, to: rep.pixelsWide, by: 3) where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        }
    }
    return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
}

func trimmed(_ name: String) -> CGImage { let image = load(name); return image.cropping(to: bounds(image))! }

let open = load("open"), closed = load("closed")
let alerts = [load("ciFailed"), load("reviewRequested"), load("approved")]
let management = trimmed("management")
let sideBar = trimmed("right-closed"), strip = trimmed("bottom-open")
/// The open side panel alone: its render may also hold the closed bar, past a transparent gap.
let sidePanel: CGImage = {
    let image = trimmed("right-open")
    let rep = NSBitmapImageRep(cgImage: image)
    let gap = (20..<rep.pixelsWide).first { x in
        stride(from: 0, to: rep.pixelsHigh, by: 3).allSatisfy { (rep.colorAt(x: x, y: $0)?.alphaComponent ?? 0) <= 0.5 }
    }
    return image.cropping(to: CGRect(x: 0, y: 0, width: gap ?? image.width, height: image.height))!
}()
let welcome = trimmed("assistant-welcome"), setup = trimmed("assistant-cards")
let island = bounds(open)
let notch = bounds(closed)
let centre = CGFloat(open.width) / 2
let icon = NSImage(contentsOfFile: "Packaging/Resources/AppIcon.icns")!

// Cards of the two-column render, measured from the island's top left corner.
func card(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGImage {
    open.cropping(to: CGRect(x: island.minX + x, y: island.minY + y, width: width, height: height))!
}
let claude = card(62, 88, 826, 383)
let pulls = card(62, 655, 826, 307)
let sprint = card(938, 88, 826, 655)

// MARK: Drawing, with the origin at the top left

func rgb(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}
let green = rgb(0x4ADE80), orange = rgb(0xFF9F5A), violet = rgb(0xA78BFA), blue = rgb(0x38BDF8), coral = rgb(0xFB7185)

func clamp(_ t: Double) -> Double { min(max(t, 0), 1) }
func ease(_ t: Double) -> Double { let p = clamp(t); return 1 - pow(1 - p, 3) }
func spring(_ t: Double) -> Double { t <= 0 ? 0 : (t > 0.9 ? 1 : 1 - exp(-7 * t) * cos(11 * t)) }
func mix(_ a: CGFloat, _ b: CGFloat, _ t: Double) -> CGFloat { a + (b - a) * CGFloat(t) }

var context: CGContext!

func fill(_ rect: CGRect, _ color: NSColor, radius: CGFloat = 0) {
    context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.setFillColor(color.cgColor); context.fillPath()
}

/// Draws with `body`, scaled and turned around `point`.
func around(_ point: CGPoint, scale: CGFloat = 1, angle: CGFloat = 0, _ body: () -> Void) {
    context.saveGState()
    context.translateBy(x: point.x, y: point.y); context.rotate(by: angle); context.scaleBy(x: scale, y: scale)
    context.translateBy(x: -point.x, y: -point.y)
    body()
    context.restoreGState()
}

func draw(_ image: CGImage, in rect: CGRect, alpha: Double = 1, radius: CGFloat = 0) {
    context.saveGState()
    if radius > 0 {
        context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.clip()
    }
    context.setAlpha(clamp(alpha))
    context.translateBy(x: rect.minX, y: rect.maxY)
    context.scaleBy(x: 1, y: -1)
    context.draw(image, in: CGRect(origin: .zero, size: rect.size))
    context.restoreGState()
}

func attributed(_ string: String, _ size: CGFloat, _ weight: NSFont.Weight, _ color: NSColor, _ alpha: Double) -> NSAttributedString {
    NSAttributedString(string: string, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color.withAlphaComponent(clamp(alpha))])
}

/// A centred line whose words jump in one after the other.
func words(_ line: String, y: CGFloat, size: CGFloat, t: Double, weight: NSFont.Weight = .heavy, color: NSColor = .white) {
    let parts = line.split(separator: " ").map(String.init)
    let space = attributed(" ", size, weight, color, 1).size().width
    let widths = parts.map { attributed($0, size, weight, color, 1).size().width }
    var x = (canvas.width - widths.reduce(0, +) - space * CGFloat(parts.count - 1)) / 2
    for (index, word) in parts.enumerated() {
        let local = t - Double(index) * 0.07
        attributed(word, size, weight, color, local * 6).draw(at: CGPoint(x: x, y: y + mix(34, 0, spring(local))))
        x += widths[index] + space
    }
}

func title(_ head: String, _ sub: String, _ t: Double, _ color: NSColor) {
    words(head, y: 30, size: 38, t: t)
    let bar = 56 * CGFloat(spring(t - 0.25))
    fill(CGRect(x: (canvas.width - bar) / 2, y: 82, width: bar, height: 5), color, radius: 2.5)
    words(sub, y: 96, size: 18, t: t - 0.3, weight: .medium, color: NSColor(white: 0.74, alpha: 1))
}

/// A label that pops over a card.
func chip(_ label: String, at point: CGPoint, color: NSColor, t: Double, angle: CGFloat = 0) {
    guard t > 0 else { return }
    let text = attributed(label, 18, .bold, rgb(0x0B0D14), 1)
    let size = CGSize(width: text.size().width + 32, height: 40)
    around(point, scale: CGFloat(spring(t)), angle: angle) {
        fill(CGRect(x: point.x - size.width / 2 + 3, y: point.y - 16, width: size.width, height: size.height),
             NSColor(white: 0, alpha: 0.35), radius: 20)
        fill(CGRect(x: point.x - size.width / 2, y: point.y - 20, width: size.width, height: size.height), color, radius: 20)
        text.draw(at: CGPoint(x: point.x - text.size().width / 2, y: point.y - text.size().height / 2))
    }
}

func appIcon(center: CGPoint, side: CGFloat) {
    guard side > 1 else { return }
    icon.draw(in: CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side),
              from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
}

func cursor(at point: CGPoint) {
    let path = CGMutablePath()
    let points: [(CGFloat, CGFloat)] = [(0, 0), (0, 25), (6, 19), (11, 29), (16, 27), (11, 17), (19, 17)]
    path.addLines(between: points.map { CGPoint(x: point.x + $0.0, y: point.y + $0.1) })
    path.closeSubpath()
    context.addPath(path); context.setFillColor(.white); context.setStrokeColor(.black); context.setLineWidth(1.5)
    context.drawPath(using: .fillStroke)
}

/// The heartbeat of the logo, drawn from left to right.
func heartbeat(y: CGFloat, progress: Double, color: NSColor) {
    let points: [(CGFloat, CGFloat)] = [(0, 0), (320, 0), (345, -12), (370, 0), (395, 0), (420, -70), (452, 55), (478, -28),
                                        (500, 0), (540, 0), (565, -16), (590, 0), (900, 0)]
    context.saveGState()
    context.clip(to: CGRect(x: 0, y: 0, width: canvas.width * CGFloat(clamp(progress)), height: canvas.height))
    context.addLines(between: points.map { CGPoint(x: $0.0, y: y + $0.1 * 0.55) })
    context.setStrokeColor(color.cgColor); context.setLineWidth(5); context.setLineJoin(.round); context.setLineCap(.round)
    context.strokePath()
    context.restoreGState()
}

/// Rings that leave a point, like the bip.
func rings(at point: CGPoint, t: Double, color: NSColor) {
    for i in 0..<3 {
        let local = (t - Double(i) * 0.18) / 0.9
        guard local > 0, local < 1 else { continue }
        let r = 80 + 330 * CGFloat(ease(local))
        context.setStrokeColor(color.withAlphaComponent(1 - local).cgColor); context.setLineWidth(4)
        context.strokeEllipse(in: CGRect(x: point.x - r, y: point.y - r, width: 2 * r, height: 2 * r))
    }
}

// MARK: Scenes

func intro(_ t: Double) {
    let middle = CGPoint(x: canvas.width / 2, y: 215)
    rings(at: middle, t: t - 0.35, color: blue)
    heartbeat(y: 545, progress: t / 0.9, color: blue)
    appIcon(center: CGPoint(x: middle.x, y: mix(-120, middle.y, spring(t))), side: 170)
    words("BIP", y: 320, size: 84, t: t - 0.35)
    words("O teu dia de trabalho, no notch.", y: 432, size: 30, t: t - 0.6, weight: .semibold, color: green)
}

/// A screen with the notch; the pointer flies to it, the island bursts open and labels pop around it.
func opening(_ t: Double) {
    title("Passa o rato pelo notch", "Tudo o que importa, num só sítio", t, violet)
    let rise = mix(500, 0, spring(t - 0.05))
    let screen = CGRect(x: 70, y: 138 + rise, width: canvas.width - 140, height: 520)
    fill(screen, rgb(0x3B2F6B), radius: 22)
    context.saveGState()
    context.clip(to: CGRect(x: 0, y: screen.minY, width: canvas.width, height: canvas.height))
    let scale = (canvas.height - 138 - 14) / island.height
    let place = { (rect: CGRect) in
        CGRect(x: canvas.width / 2 + (rect.minX - centre) * scale, y: screen.minY + (rect.minY - island.minY) * scale,
               width: rect.width * scale, height: rect.height * scale)
    }
    let p = spring(t - 0.85)
    let whole = place(CGRect(x: 0, y: 0, width: CGFloat(open.width), height: CGFloat(open.height)))
    if p <= 0 {
        draw(closed, in: whole)
    } else {
        let start = place(notch), end = place(island)
        let width = max(mix(start.width, end.width, p), 10), height = max(mix(start.height, end.height, p), 10)
        let shape = CGRect(x: canvas.width / 2 - width / 2, y: screen.minY, width: width, height: height)
        context.saveGState()
        context.clip(to: shape)
        fill(shape.insetBy(dx: 0, dy: -30).offsetBy(dx: 0, dy: -30).union(shape), .black, radius: 30)
        around(CGPoint(x: canvas.width / 2, y: screen.minY), scale: CGFloat(min(0.7 + 0.3 * p, 1.02))) {
            draw(open, in: whole, alpha: p * 1.6 - 0.2)
        }
        context.restoreGState()
    }
    context.restoreGState()
    let go = ease((t - 0.3) / 0.55)
    cursor(at: CGPoint(x: mix(800, 462, go), y: mix(560, 138 + 12, go) + rise))
    chip("Claude", at: CGPoint(x: 148, y: 250), color: orange, t: t - 1.35, angle: -0.07)
    chip("Pull requests", at: CGPoint(x: 140, y: 392), color: violet, t: t - 1.5, angle: 0.05)
    chip("Jira", at: CGPoint(x: 752, y: 262), color: blue, t: t - 1.65, angle: 0.07)
    chip("Música e foco", at: CGPoint(x: 756, y: 470), color: green, t: t - 1.8, angle: -0.05)
}

/// One card flying in from a side, tilted, with labels popping on it.
func feature(_ image: CGImage, _ head: String, _ sub: String, _ color: NSColor, from side: CGVector,
             chips: [(String, CGPoint)], _ t: Double) {
    title(head, sub, t, color)
    let width = CGFloat(image.width), height = CGFloat(image.height)
    let scale = min(700 / width, 420 / height)
    let size = CGSize(width: width * scale, height: height * scale)
    let p = spring(t - 0.12)
    let middle = CGPoint(x: canvas.width / 2, y: 358)
    let at = CGPoint(x: middle.x + mix(side.dx, 0, p), y: middle.y + mix(side.dy, 0, p))
    around(at, angle: CGFloat((1 - p) * (side.dx > 0 ? 0.16 : -0.16))) {
        let rect = CGRect(x: at.x - size.width / 2, y: at.y - size.height / 2, width: size.width, height: size.height)
        fill(rect.offsetBy(dx: 14, dy: 16), color, radius: 30 * scale)
        draw(image, in: rect, radius: 30 * scale)
    }
    for (index, item) in chips.enumerated() {
        chip(item.0, at: item.1, color: color, t: t - 0.75 - Double(index) * 0.2, angle: index % 2 == 0 ? 0.06 : -0.06)
    }
}

func alerting(_ t: Double) {
    title("Avisa-te na hora", "Sem andar a abrir o GitHub de cinco em cinco minutos", t, coral)
    let step = 1.15
    let index = min(Int(t / step), alerts.count - 1)
    let local = t - Double(index) * step
    let crop = CGRect(x: centre - 440, y: notch.minY, width: 880, height: 340)
    let width: CGFloat = 820
    let rect = CGRect(x: (canvas.width - width) / 2, y: 170, width: width, height: width * crop.height / crop.width)
    fill(CGRect(x: 40, y: rect.minY, width: canvas.width - 80, height: 400), rgb(0x4A2338), radius: 22)
    let shake = index == 0 && local < 0.45 ? CGFloat(sin(local * 45) * (0.45 - local) * 26) : 0
    let drop = CGFloat(spring(local))
    context.saveGState()
    context.clip(to: CGRect(x: 0, y: rect.minY, width: canvas.width, height: canvas.height))
    draw(alerts[index].cropping(to: crop)!, in: rect.offsetBy(dx: shake, dy: -(1 - drop) * 150))
    context.restoreGState()
    let labels = [("CI falhou", coral), ("Pedem o teu review", blue), ("PR aprovado", green)]
    chip(labels[index].0, at: CGPoint(x: canvas.width / 2, y: 520), color: labels[index].1, t: local - 0.2)
}

func sprintHealth(_ t: Double) {
    title("A saúde da sprint inteira", "Burndown com previsão, fluxo, bugs e velocity", t, blue)
    let width = 820 * mix(0.55, 1, spring(t - 0.1))
    let height = width * CGFloat(management.height) / CGFloat(management.width)
    draw(management, in: CGRect(x: (canvas.width - width) / 2, y: 355 - height / 2, width: width, height: height), radius: 18)
    chip("Burndown", at: CGPoint(x: 120, y: 318), color: blue, t: t - 0.8, angle: -0.07)
    chip("Velocity", at: CGPoint(x: 790, y: 522), color: green, t: t - 1.0, angle: 0.06)
}

func assistant(_ t: Double) {
    title("Pronta em minutos", "Um assistente liga as contas e monta a tua ilha, com perfis", t, green)
    let pairs: [(CGImage, CGPoint, CGFloat, Double, CGFloat, CGFloat)] = [
        (welcome, CGPoint(x: 240, y: 345), -0.05, 0.1, -600, 390), (setup, CGPoint(x: 620, y: 420), 0.04, 0.75, 700, 500)]
    for (image, middle, angle, delay, from, room) in pairs {
        let p = spring(t - delay)
        guard t > delay else { continue }
        let scale = min(room / CGFloat(image.width), 400 / CGFloat(image.height))
        let size = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        let at = CGPoint(x: mix(middle.x + from, middle.x, p), y: middle.y)
        around(at, angle: angle * CGFloat(p)) {
            let rect = CGRect(x: at.x - size.width / 2, y: at.y - size.height / 2, width: size.width, height: size.height)
            fill(rect.offsetBy(dx: 10, dy: 12), green, radius: 18)
            draw(image, in: rect, radius: 18)
        }
    }
}

/// The island dragged from the notch to the side of a screen, opening there and then from the bottom.
func anywhere(_ t: Double) {
    title("Leva-a para onde quiseres", "Em todos os monitores, em qualquer borda, com ou sem notch", t, orange)
    let screen = CGRect(x: 70, y: 138 + mix(500, 0, spring(t - 0.05)), width: canvas.width - 140, height: 440)
    fill(screen, rgb(0x4A2C1C), radius: 22)
    context.saveGState()
    context.addPath(CGPath(roundedRect: screen, cornerWidth: 22, cornerHeight: 22, transform: nil))
    context.clip()
    let go = ease((t - 0.55) / 0.75)
    let from = CGPoint(x: screen.midX, y: screen.minY + 16), to = CGPoint(x: screen.maxX - 16, y: screen.midY)
    let at = CGPoint(x: mix(from.x, to.x, go), y: mix(from.y, to.y, go) + CGFloat(sin(go * .pi)) * 90)
    let bar = CGSize(width: 40, height: 40 * CGFloat(sideBar.height) / CGFloat(sideBar.width))
    if go <= 0 {
        fill(CGRect(x: from.x - 75, y: screen.minY - 12, width: 150, height: 44), .black, radius: 12)
    } else if go < 1 {
        // Where it will land, and the island on its way there.
        let target = CGRect(x: screen.maxX - bar.width - 4, y: to.y - bar.height / 2, width: bar.width, height: bar.height)
        context.setStrokeColor(orange.cgColor); context.setLineWidth(2.5); context.setLineDash(phase: 0, lengths: [8, 6])
        context.addPath(CGPath(roundedRect: target, cornerWidth: 14, cornerHeight: 14, transform: nil)); context.strokePath()
        context.setLineDash(phase: 0, lengths: [])
        let width = mix(150, 34, go), height = mix(36, 110, go)
        fill(CGRect(x: at.x - width / 2, y: at.y - height / 2, width: width, height: height), .black, radius: 15)
    } else {
        let open = spring(t - 1.6) - ease((t - 2.85) / 0.25)
        if open < 0.02, t < 3.15 {
            draw(sideBar, in: CGRect(x: screen.maxX - bar.width, y: to.y - bar.height / 2, width: bar.width, height: bar.height))
        } else if open > 0.02 {
            let height: CGFloat = 420, width = height * CGFloat(sidePanel.width) / CGFloat(sidePanel.height)
            draw(sidePanel, in: CGRect(x: screen.maxX - width * CGFloat(open), y: screen.midY - height / 2, width: width, height: height))
        }
    }
    let up = spring(t - 3.15)
    if up > 0 {
        let width: CGFloat = 720, height = width * CGFloat(strip.height) / CGFloat(strip.width)
        draw(strip, in: CGRect(x: screen.midX - width / 2, y: screen.maxY - height * CGFloat(up), width: width, height: height))
    }
    context.restoreGState()
    if t > 0.3, t < 1.6 { cursor(at: CGPoint(x: at.x + 4, y: at.y + 4)) }
    chip("No notch", at: CGPoint(x: 175, y: 215), color: orange, t: min(t - 0.3, 1.3 - t), angle: -0.06)
    chip("Numa lateral", at: CGPoint(x: 520, y: 260), color: orange, t: min(t - 1.75, 3.0 - t), angle: 0.05)
    chip("Em baixo", at: CGPoint(x: 450, y: 300), color: orange, t: t - 3.5, angle: -0.04)
    chip("Em todos os monitores", at: CGPoint(x: 450, y: 210), color: green, t: t - 3.8, angle: 0.04)
}

func outro(_ t: Double) {
    let middle = CGPoint(x: canvas.width / 2, y: 170)
    rings(at: middle, t: t - 0.3, color: green)
    appIcon(center: middle, side: 160 * CGFloat(spring(t)))
    words("Instala a BIP", y: 280, size: 58, t: t - 0.15)
    words("Descarrega o DMG e arrasta para Aplicações", y: 364, size: 24, t: t - 0.4, weight: .medium)
    chip("Descarregar no GitHub ↓", at: CGPoint(x: canvas.width / 2, y: 452), color: green, t: t - 0.8)
    words("macOS 14 ou superior · Apple Silicon", y: 495, size: 17, t: t - 1.0, weight: .regular, color: NSColor(white: 0.65, alpha: 1))
    heartbeat(y: 565, progress: (t - 0.6) / 0.9, color: green)
}

let scenes: [(seconds: Double, backdrop: NSColor, draw: (Double) -> Void)] = [
    (2.3, rgb(0x0B1020), intro),
    (3.6, rgb(0x1A1438), opening),
    (2.2, rgb(0x2A1710), { feature(claude, "Sabe quanto te resta", "O uso do Claude, antes de acabar", orange,
                                    from: CGVector(dx: 900, dy: 0),
                                    chips: [("Sessão e semana", CGPoint(x: 700, y: 196)), ("Custo estimado", CGPoint(x: 220, y: 540))], $0) }),
    (2.2, rgb(0x1D1440), { feature(pulls, "PRs sob controlo", "Os teus e os que esperam por ti", violet,
                                    from: CGVector(dx: -900, dy: 0),
                                    chips: [("CI", CGPoint(x: 118, y: 232)), ("Aprovações", CGPoint(x: 330, y: 505)), ("Conflitos", CGPoint(x: 660, y: 498))], $0) }),
    (2.3, rgb(0x0A2436), { feature(sprint, "A tua sprint do Jira", "Sem abrir o quadro", blue,
                                    from: CGVector(dx: 0, dy: 600),
                                    chips: [("As minhas", CGPoint(x: 108, y: 240)), ("Aprovações", CGPoint(x: 788, y: 385)), ("Bloqueadas", CGPoint(x: 108, y: 505))], $0) }),
    (3.45, rgb(0x2B0F1E), alerting),
    (2.3, rgb(0x081C2E), sprintHealth),
    (4.6, rgb(0x24140C), anywhere),
    (2.9, rgb(0x0B2318), assistant),
    (3.4, rgb(0x0B1020), outro),
]

// MARK: Frames; a frame equal to the one before only lengthens it

/// How long the next scene's colour takes to sweep over the current one, and then off the new one.
let sweep = 0.2

func band(_ color: NSColor, from: CGFloat, to: CGFloat) {
    let slant: CGFloat = 160
    let left = from * (canvas.width + slant) - slant, right = to * (canvas.width + slant) - slant
    context.addLines(between: [CGPoint(x: left + slant, y: 0), CGPoint(x: right + slant, y: 0),
                               CGPoint(x: right, y: canvas.height), CGPoint(x: left, y: canvas.height)])
    context.closePath(); context.setFillColor(color.cgColor); context.fillPath()
}

var frames: [(image: CGImage, delay: Double)] = []
var last = Data()
for (number, scene) in scenes.enumerated() {
    let count = Int((scene.seconds * fps).rounded())
    let next = scenes[(number + 1) % scenes.count].backdrop.blended(withFraction: 0.35, of: .white)!
    let own = scene.backdrop.blended(withFraction: 0.35, of: .white)!
    for i in 0..<count {
        context = CGContext(data: nil, width: Int(canvas.width), height: Int(canvas.height), bitsPerComponent: 8,
                            bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: canvas.height); context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .high
        fill(CGRect(origin: .zero, size: canvas), scene.backdrop)
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        let t = Double(i) / fps
        scene.draw(t)
        if t < sweep { band(own, from: CGFloat(ease(t / sweep)), to: 1.01) }
        let leaving = (t - (scene.seconds - sweep)) / sweep
        if leaving > 0 { band(next, from: -0.01, to: CGFloat(ease(leaving + 1 / (fps * sweep)))) }
        let data = Data(bytes: context.data!, count: context.bytesPerRow * context.height)
        if data == last { frames[frames.count - 1].delay += 1 / fps } else { frames.append((context.makeImage()!, 1 / fps)) }
        last = data
    }
}

let url = URL(fileURLWithPath: args[1])
let gif = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames.count, nil)!
CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for frame in frames {
    CGImageDestinationAddImage(gif, frame.image,
        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: frame.delay]] as CFDictionary)
}
guard CGImageDestinationFinalize(gif) else { fatalError("falhou") }
print("\(frames.count) fotogramas, \(scenes.reduce(0) { $0 + $1.seconds }) s")
