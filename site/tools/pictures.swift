// Saves the pictures drawn in pictures.html to site/public/pictures/. Run by pictures.py with a list of [name, language, words] on standard input.
import WebKit

final class Camera: NSObject, WKNavigationDelegate {
    let view = WKWebView(frame: NSRect(x: 0, y: 0, width: 1200, height: 800))
    var left: [[Any]]
    init(_ list: [[Any]]) { left = list }
    func webView(_ view: WKWebView, didFinish navigation: WKNavigation!) { next() }
    func next() {
        guard let one = left.popLast() else { exit(0) }
        let words = String(decoding: try! JSONSerialization.data(withJSONObject: one), as: UTF8.self)
        view.evaluateJavaScript("draw(...\(words))") { size, error in
            guard let size = size as? [Double] else { print(one[0], one[1], error as Any); exit(1) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.shoot("\(one[0]).\(one[1]).png", NSRect(x: 0, y: 0, width: size[0], height: size[1])) }
        }
    }
    func shoot(_ name: String, _ area: NSRect) {
        let setup = WKSnapshotConfiguration(); setup.rect = area; setup.snapshotWidth = NSNumber(value: area.width * 2)
        view.takeSnapshot(with: setup) { image, error in
            guard let image, let picture = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { print(error as Any); exit(1) }
            let width = Int(area.width * 2), height = Int(area.height * 2)   // twice as sharp, in the colors of the web
            let canvas = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
            canvas.interpolationQuality = .high
            canvas.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
            try! NSBitmapImageRep(cgImage: canvas.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(filePath: CommandLine.arguments[1]).appending(path: name))
            self.next()
        }
    }
}

let camera = Camera(try! JSONSerialization.jsonObject(with: FileHandle.standardInput.readDataToEndOfFile()) as! [[Any]])
let site = URL(filePath: "site/tools").standardizedFileURL
camera.view.navigationDelegate = camera
camera.view.loadFileURL(site.appending(path: "pictures.html"), allowingReadAccessTo: site.deletingLastPathComponent())
NSApplication.shared.run()
