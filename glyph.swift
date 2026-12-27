import AppKit

/// 音符＋下載箭頭，座標以 100×100 為單位（原點在左下）
func strokeGlyph(_ c: CGContext, in r: CGRect, color: CGColor, width: CGFloat = 9) {
    c.saveGState()
    c.translateBy(x: r.minX, y: r.minY)
    c.scaleBy(x: r.width / 100, y: r.height / 100)
    c.setStrokeColor(color)
    c.setLineWidth(width)
    c.setLineCap(.round)
    c.setLineJoin(.round)
    // 符桿
    c.move(to: CGPoint(x: 48, y: 90)); c.addLine(to: CGPoint(x: 48, y: 28))
    // 符尾
    c.move(to: CGPoint(x: 48, y: 90))
    c.addCurve(to: CGPoint(x: 72, y: 65), control1: CGPoint(x: 50, y: 79), control2: CGPoint(x: 76, y: 81))
    // 箭頭
    c.move(to: CGPoint(x: 27, y: 48)); c.addLine(to: CGPoint(x: 48, y: 27)); c.addLine(to: CGPoint(x: 69, y: 48))
    // 底線
    c.move(to: CGPoint(x: 23, y: 7)); c.addLine(to: CGPoint(x: 73, y: 7))
    c.strokePath()
    c.restoreGState()
}

/// 選單列用的單色圖示，會自動配合深淺色
func menuBarIcon() -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
        guard let c = NSGraphicsContext.current?.cgContext else { return false }
        strokeGlyph(c, in: rect, color: NSColor.black.cgColor, width: 9)
        return true
    }
    image.isTemplate = true
    return image
}
