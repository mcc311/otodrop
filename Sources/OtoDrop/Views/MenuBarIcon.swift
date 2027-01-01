import AppKit

/// Note + download arrow on a 100×100 grid (origin at bottom left)
func strokeGlyph(_ c: CGContext, in r: CGRect, color: CGColor, width: CGFloat = 9, baseline: Bool = true) {
    c.saveGState()
    c.translateBy(x: r.minX, y: r.minY)
    c.scaleBy(x: r.width / 100, y: r.height / 100)
    c.setStrokeColor(color)
    c.setLineWidth(width)
    c.setLineCap(.round)
    c.setLineJoin(.round)
    // Stem
    c.move(to: CGPoint(x: 48, y: 90)); c.addLine(to: CGPoint(x: 48, y: 28))
    // Flag
    c.move(to: CGPoint(x: 48, y: 90))
    c.addCurve(to: CGPoint(x: 72, y: 65), control1: CGPoint(x: 50, y: 79), control2: CGPoint(x: 76, y: 81))
    // Arrow
    c.move(to: CGPoint(x: 27, y: 48)); c.addLine(to: CGPoint(x: 48, y: 27)); c.addLine(to: CGPoint(x: 69, y: 48))
    if baseline { c.move(to: CGPoint(x: 23, y: 7)); c.addLine(to: CGPoint(x: 73, y: 7)) }
    c.strokePath()
    c.restoreGState()
}

/// Single-color menu bar icon that adapts to light and dark. The dot means that a new version is available.
func menuBarIcon(dot: Bool = false) -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
        guard let c = NSGraphicsContext.current?.cgContext else { return false }
        // The note moves left to make room for the dot
        strokeGlyph(c, in: dot ? rect.offsetBy(dx: -3.2, dy: 0) : rect, color: NSColor.black.cgColor, width: 9)
        if dot { c.fillEllipse(in: CGRect(x: rect.maxX - 5.5, y: rect.maxY - 6, width: 5.5, height: 5.5)) }
        return true
    }
    image.isTemplate = true
    return image
}
