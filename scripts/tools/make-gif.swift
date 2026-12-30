// Joins same-sized island renders into a looping GIF, cropped to what any frame draws, over a plain backdrop
// (a GIF has no soft transparency). Usage: swift scripts/tools/make-gif.swift <out.gif> <width> <png:seconds>...
import AppKit
import ImageIO
import UniformTypeIdentifiers

let args = Array(CommandLine.arguments.dropFirst())
guard args.count >= 3, let maxWidth = Int(args[1]) else { fatalError("uso: make-gif <saida.gif> <largura> <png:segundos>...") }

let frames: [(image: CGImage, delay: Double)] = args.dropFirst(2).map { arg in
    let parts = arg.split(separator: ":")
    guard parts.count == 2, let delay = Double(parts[1]),
          let data = try? Data(contentsOf: URL(fileURLWithPath: String(parts[0]))),
          let image = NSBitmapImageRep(data: data)?.cgImage else { fatalError("frame inválido: \(arg)") }
    return (image, delay)
}

// The union of the drawn pixels of every frame, so the island does not jump from one to the next.
var (minX, minY, maxX, maxY) = (Int.max, Int.max, -1, -1)
for frame in frames {
    let rep = NSBitmapImageRep(cgImage: frame.image)
    for y in stride(from: 0, to: rep.pixelsHigh, by: 2) {
        for x in stride(from: 0, to: rep.pixelsWide, by: 2) where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.02 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        }
    }
}
guard maxX >= 0 else { fatalError("frames vazios") }

// Room around the island, but none above it: it hangs from the top edge of the screen.
let margin = 24
let left = max(minX - margin, 0)
let crop = CGRect(x: left, y: minY,
                  width: min(maxX + margin, frames[0].image.width - 1) - left + 1,
                  height: min(maxY + margin, frames[0].image.height - 1) - minY + 1)
let scale = min(1, Double(maxWidth) / crop.width)
let size = CGSize(width: (crop.width * scale).rounded(), height: (crop.height * scale).rounded())

let url = URL(fileURLWithPath: args[0])
guard let gif = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames.count, nil) else {
    fatalError("não consigo escrever \(args[0])")
}
CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for frame in frames {
    guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                  bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
          let cropped = frame.image.cropping(to: crop) else { fatalError("frame") }
    context.setFillColor(CGColor(srgbRed: 0.24, green: 0.29, blue: 0.38, alpha: 1))
    context.fill(CGRect(origin: .zero, size: size))
    context.interpolationQuality = .high
    context.draw(cropped, in: CGRect(origin: .zero, size: size))
    CGImageDestinationAddImage(gif, context.makeImage()!,
        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: frame.delay]] as CFDictionary)
}
guard CGImageDestinationFinalize(gif) else { fatalError("falhou: \(args[0])") }
