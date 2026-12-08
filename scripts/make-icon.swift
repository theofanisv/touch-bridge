// Draws TouchBridge's app icon and writes Resources/AppIcon.icns: a touch screen with a touch ripple, on the
// rounded square macOS icons share. Drawn from shapes, so it can be changed here and regenerated:
//
//     swift scripts/make-icon.swift [--preview path.png]
import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let output = root.appendingPathComponent("Resources/AppIcon.icns")

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// The macOS icon outline: a superellipse filling `rect`.
func squircle(_ rect: CGRect, exponent n: CGFloat = 5) -> CGPath {
    let path = CGMutablePath()
    for i in 0..<1440 {
        let t = CGFloat(i) / 1440 * 2 * .pi
        let (c, s) = (cos(t), sin(t))
        let point = CGPoint(x: rect.midX + rect.width / 2 * (c < 0 ? -1 : 1) * pow(abs(c), 2 / n),
                            y: rect.midY + rect.height / 2 * (s < 0 ? -1 : 1) * pow(abs(s), 2 / n))
        i == 0 ? path.move(to: point) : path.addLine(to: point)
    }
    path.closeSubpath()
    return path
}

func fill(_ context: CGContext, _ path: CGPath, top: CGColor, bottom: CGColor) {
    context.saveGState()
    context.addPath(path)
    context.clip()
    let box = path.boundingBox
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [top, bottom] as CFArray, locations: nil)!
    context.drawLinearGradient(gradient, start: CGPoint(x: box.midX, y: box.minY), end: CGPoint(x: box.midX, y: box.maxY), options: [])
    context.restoreGState()
}

/// Draws the icon on a 1024-unit canvas, y downwards. `scale` converts units to pixels (shadows are in pixels).
func drawIcon(_ context: CGContext, scale: CGFloat) {
    func shadow(y: CGFloat, blur: CGFloat, alpha: CGFloat) {
        context.setShadow(offset: CGSize(width: 0, height: -y * scale), blur: blur * scale, color: rgb(0x000000, alpha))
    }

    // The rounded square, with a soft shadow and light from above.
    let body = squircle(CGRect(x: 100, y: 100, width: 824, height: 824))
    context.saveGState()
    shadow(y: 12, blur: 28, alpha: 0.32)
    context.addPath(body)
    context.setFillColor(rgb(0x3550E0))
    context.fillPath()
    context.restoreGState()
    fill(context, body, top: rgb(0x5C8DFF), bottom: rgb(0x2E3CC9))
    fill(context, body, top: rgb(0xFFFFFF, 0.16), bottom: rgb(0xFFFFFF, 0))

    // The display on its stand.
    let screen = CGRect(x: 202, y: 250, width: 620, height: 420)
    let stand = CGMutablePath()
    stand.addRect(CGRect(x: 488, y: 660, width: 48, height: 64))
    stand.addPath(CGPath(roundedRect: CGRect(x: 392, y: 716, width: 240, height: 30), cornerWidth: 15, cornerHeight: 15, transform: nil))
    fill(context, stand, top: rgb(0xD6DEFF), bottom: rgb(0xB8C5FF))
    context.saveGState()
    shadow(y: 10, blur: 26, alpha: 0.30)
    context.addPath(CGPath(roundedRect: screen, cornerWidth: 44, cornerHeight: 44, transform: nil))
    context.setFillColor(rgb(0xF4F6FF))
    context.fillPath()
    context.restoreGState()
    fill(context, CGPath(roundedRect: screen, cornerWidth: 44, cornerHeight: 44, transform: nil), top: rgb(0xFFFFFF), bottom: rgb(0xDCE3FF))
    let glassRect = screen.insetBy(dx: 26, dy: 26)
    let glass = CGPath(roundedRect: glassRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
    fill(context, glass, top: rgb(0x172051), bottom: rgb(0x2A3A86))

    // A touch, rippling out across the glass.
    context.saveGState()
    context.addPath(glass)
    context.clip()
    let touch = CGPoint(x: glassRect.midX - 24, y: glassRect.midY - 8)
    for (radius, width, alpha) in [(CGFloat(200), CGFloat(10), CGFloat(0.16)), (140, 13, 0.32), (88, 16, 0.6)] {
        context.setStrokeColor(rgb(0xBFEFFF, alpha))
        context.setLineWidth(width)
        context.strokeEllipse(in: CGRect(x: touch.x - radius, y: touch.y - radius, width: radius * 2, height: radius * 2))
    }
    context.setFillColor(rgb(0xFFFFFF))
    context.fillEllipse(in: CGRect(x: touch.x - 40, y: touch.y - 40, width: 80, height: 80))
    context.restoreGState()

    // The finger making it, reaching in from the corner.
    let fingerWidth: CGFloat = 150
    context.saveGState()
    context.addPath(body)
    context.clip()
    context.translateBy(x: touch.x, y: touch.y)
    context.rotate(by: 64 * .pi / 180)
    let finger = CGPath(roundedRect: CGRect(x: -fingerWidth * 0.3, y: -fingerWidth / 2, width: 760, height: fingerWidth),
                        cornerWidth: fingerWidth / 2, cornerHeight: fingerWidth / 2, transform: nil)
    context.saveGState()
    shadow(y: 14, blur: 30, alpha: 0.38)
    context.addPath(finger)
    context.setFillColor(rgb(0xEEF2FF))
    context.fillPath()
    context.restoreGState()
    fill(context, finger, top: rgb(0xFFFFFF), bottom: rgb(0xD3DCFF))
    let nail = CGPath(roundedRect: CGRect(x: -fingerWidth * 0.3 + 18, y: -fingerWidth * 0.3, width: fingerWidth * 0.74, height: fingerWidth * 0.6),
                      cornerWidth: 30, cornerHeight: 30, transform: nil)
    fill(context, nail, top: rgb(0xF7F9FF), bottom: rgb(0xC9D4FA))
    context.restoreGState()
}

func png(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    let graphics = NSGraphicsContext(bitmapImageRep: rep)!
    let context = graphics.cgContext
    let scale = CGFloat(size) / 1024
    context.setShouldAntialias(true)
    context.interpolationQuality = .high
    context.translateBy(x: 0, y: CGFloat(size))
    context.scaleBy(x: scale, y: -scale)
    drawIcon(context, scale: scale)
    graphics.flushGraphics()
    return rep.representation(using: .png, properties: [:])!
}

let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("TouchBridge-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }
for points in [16, 32, 128, 256, 512] {
    try png(size: points).write(to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
    try png(size: points * 2).write(to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }
print("Wrote \(output.path)")

if let index = CommandLine.arguments.firstIndex(of: "--preview"), CommandLine.arguments.indices.contains(index + 1) {
    try png(size: 1024).write(to: URL(fileURLWithPath: CommandLine.arguments[index + 1]))
    print("Preview: \(CommandLine.arguments[index + 1])")
}
