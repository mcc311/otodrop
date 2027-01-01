import AppKit
// Draws the app icon. From the project folder:
//   swiftc icon/main.swift Sources/OtoDrop/Views/MenuBarIcon.swift -o /tmp/makeicon
//   /tmp/makeicon /tmp/AppIcon.iconset && iconutil -c icns /tmp/AppIcon.iconset -o icon/AppIcon.icns
let out = URL(fileURLWithPath: CommandLine.arguments[1])
try! FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ h: Int) -> CGColor { CGColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1) }
/// Water below `height`, in waves of 400
func sea(_ c: CGContext, height: CGFloat, from start: CGFloat, color: CGColor) {
    c.move(to: CGPoint(x: start, y: height))
    for x in stride(from: start, to: 1024, by: 400) {
        c.addQuadCurve(to: CGPoint(x: x + 200, y: height), control: CGPoint(x: x + 100, y: height + 68))
        c.addQuadCurve(to: CGPoint(x: x + 400, y: height), control: CGPoint(x: x + 300, y: height - 68))
    }
    c.addLine(to: CGPoint(x: 1500, y: 0)); c.addLine(to: CGPoint(x: start, y: 0)); c.closePath()
    c.setFillColor(color); c.fillPath()
}
for pt in [16, 32, 128, 256, 512] { for scale in [1, 2] {
    let px = pt * scale
    let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    let box = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: box, cornerWidth: 185, cornerHeight: 185, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -CGFloat(px) / 100), blur: CGFloat(px) / 40, color: CGColor(gray: 0, alpha: 0.3))
    c.addPath(shape); c.setFillColor(rgb(0xFB3F58)); c.fillPath()
    c.restoreGState()
    c.addPath(shape); c.clip()
    sea(c, height: 266, from: -100, color: rgb(0xB91E38))
    // Thicker lines at small sizes so they stay sharp
    strokeGlyph(c, in: CGRect(x: 188, y: 200, width: 671, height: 671), color: rgb(0xFFFFFF), width: px <= 32 ? 13 : 11, baseline: false)
    sea(c, height: 205, from: -285, color: rgb(0x821227))
    let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent("icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"))
} }
