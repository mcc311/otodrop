import AppKit
// Draws the app icon. From the project folder:
//   swiftc icon/main.swift Sources/OtoDrop/Views/MenuBarIcon.swift -o /tmp/makeicon
//   /tmp/makeicon /tmp/AppIcon.iconset && iconutil -c icns /tmp/AppIcon.iconset -o icon/AppIcon.icns
let out = URL(fileURLWithPath: CommandLine.arguments[1])
try! FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ h: Int) -> CGColor { CGColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1) }
for pt in [16, 32, 128, 256, 512] { for scale in [1, 2] {
    let px = pt * scale
    let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    let box = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: box, cornerWidth: 185, cornerHeight: 185, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -CGFloat(px) / 100), blur: CGFloat(px) / 40, color: CGColor(gray: 0, alpha: 0.3))
    c.addPath(shape); c.setFillColor(rgb(0xE8365D)); c.fillPath()
    c.restoreGState()
    c.addPath(shape); c.clip()
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [rgb(0xFF8A5B), rgb(0xF0436A), rgb(0xB92B8A)] as CFArray, locations: [0, 0.5, 1])!,
                         start: CGPoint(x: 200, y: 924), end: CGPoint(x: 824, y: 100), options: [])
    // Thicker lines at small sizes so they stay sharp
    strokeGlyph(c, in: px <= 32 ? CGRect(x: 172, y: 172, width: 680, height: 680) : CGRect(x: 222, y: 218, width: 590, height: 590), color: rgb(0xFFFFFF), width: px <= 32 ? 11 : 9.5)
    let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent("icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"))
} }
