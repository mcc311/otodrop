import SwiftUI
import XCTest
@testable import OtoDrop

/// Draws the app in every language. Run with: OTODROP_SCREENSHOTS=<folder> swift test --filter ScreenshotTests
/// The picture is Big Buck Bunny (CC BY 3.0, Blender Foundation).
@MainActor
final class ScreenshotTests: XCTestCase {
    /// Draws its controls as if it were the front window
    private final class FrontWindow: NSWindow {
        override var isKeyWindow: Bool { true }
        override var isMainWindow: Bool { true }
    }
    private struct Loader: PreviewLoading {
        let sample: VideoPreview
        func preview(of url: String) async throws -> VideoPreview { sample }
    }

    func testDrawScreenshots() async throws {
        guard let path = ProcessInfo.processInfo.environment["OTODROP_SCREENSHOTS"] else { throw XCTSkip("only on request") }
        let output = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        NSApplication.shared.appearance = NSAppearance(named: .aqua)
        Localization.bundle = Bundle(path: project.appendingPathComponent("lang").path)!
        defer { Localization.bundle = .main; Localization.language = "" }

        let image = try await NSImage(data: URLSession.shared.data(from: URL(string: "https://i.ytimg.com/vi/aqz-KE-bpKQ/mqdefault.jpg")!).0)
        let sample = VideoPreview(url: "https://www.youtube.com/watch?v=aqz-KE-bpKQ", title: "Big Buck Bunny 60fps 4K - Official Blender Foundation Short Film",
                                  channel: "Blender", duration: "10:35", coverURL: nil, info: Data(), cover: image)
        let ready = try temporaryFolder(self), empty = try temporaryFolder(self)
        for tool in ToolLocator.required { try writeScript("", to: ready.appendingPathComponent(tool)) }

        for language in Localization.languages {
            let preferences = Preferences(defaults: freshDefaults(self))
            preferences.language = language
            func panel(_ folder: URL, link: String) -> (Panel, PanelModel, DownloadStore, Toolbox) {
                let locator = ToolLocator(support: folder, directories: [folder.path]), ytDlp = YtDlp(locator)
                let model = PanelModel(locator: locator, loader: Loader(sample: sample), clipboard: { nil })
                let store = DownloadStore(ytDlp: ytDlp), toolbox = Toolbox(locator: locator, installer: ToolInstaller(locator: locator, releases: GitHubReleases(), isBusy: { false }))
                model.text = link
                return (Panel(downloads: store, model: model, preferences: preferences, toolbox: toolbox, openSettings: {}), model, store, toolbox)
            }
            let (main, model, store, toolbox) = panel(ready, link: sample.url)
            await eventually { model.preview != nil }
            let running = DownloadJob(sample, DownloadOptions(video: true)), done = DownloadJob(sample, DownloadOptions())
            running.progress = 0.62; done.state = .done
            store.jobs = [running, done]; store.activeCount = 1
            let left = await draw(main)
            preferences.options.video = true
            let right = await draw(SettingsView(preferences: preferences, toolbox: toolbox))
            try save(compose(left, right), to: output.appendingPathComponent(language == "en" ? "screenshot.png" : "screenshot.\(language).png"))
            if ["en", "zh-Hant", "de"].contains(language) { try save(await draw(panel(empty, link: "").0), to: output.appendingPathComponent("setup.\(language).png")) }
        }
    }

    private func draw(_ view: some View) async -> NSBitmapImageRep {
        let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)).environment(\.controlActiveState, .key))
        host.frame.size = host.fittingSize
        let window = FrontWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.orderBack(nil)
        try? await Task.sleep(for: .milliseconds(700))
        host.frame.size = host.fittingSize
        window.makeFirstResponder(nil)
        try? await Task.sleep(for: .milliseconds(200))
        let picture = bitmap(host.bounds.size)
        host.cacheDisplay(in: host.bounds, to: picture)
        window.close()
        return picture
    }

    private func bitmap(_ size: NSSize) -> NSBitmapImageRep {
        let picture = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                       samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        picture.size = size
        return picture
    }

    private func compose(_ left: NSBitmapImageRep, _ right: NSBitmapImageRep) -> NSBitmapImageRep {
        let margin = 40.0, gap = 32.0
        let size = NSSize(width: left.size.width + right.size.width + gap + margin * 2, height: max(left.size.height, right.size.height) + margin * 2)
        let picture = bitmap(size)
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: picture)
        NSGradient(colors: [NSColor(srgbRed: 1, green: 0.86, blue: 0.79, alpha: 1), NSColor(srgbRed: 0.93, green: 0.78, blue: 0.9, alpha: 1)])!
            .draw(in: NSRect(origin: .zero, size: size), angle: -45)
        for (part, x) in [(left, margin), (right, margin + left.size.width + gap)] {
            let box = NSRect(x: x, y: size.height - margin - part.size.height, width: part.size.width, height: part.size.height)
            let outline = NSBezierPath(roundedRect: box, xRadius: 12, yRadius: 12)
            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = .black.withAlphaComponent(0.25); shadow.shadowBlurRadius = 18; shadow.shadowOffset = NSSize(width: 0, height: -6)
            shadow.set(); NSColor.white.setFill(); outline.fill()
            NSGraphicsContext.restoreGraphicsState()
            NSGraphicsContext.saveGraphicsState()
            outline.addClip(); part.draw(in: box)
            NSGraphicsContext.restoreGraphicsState()
        }
        return picture
    }

    private func save(_ picture: NSBitmapImageRep, to file: URL) throws {
        try XCTUnwrap(picture.representation(using: .png, properties: [:])).write(to: file)
    }
}

@MainActor
final class SettingsWindowTests: XCTestCase {
    func testOpensInTheMiddleAndFollowsTheLanguage() async throws {
        _ = NSApplication.shared
        Localization.bundle = Bundle(path: project.appendingPathComponent("lang").path)!
        defer { Localization.bundle = .main; Localization.language = "" }
        let preferences = Preferences(defaults: freshDefaults(self)), folder = try temporaryFolder(self), locator = ToolLocator(support: folder, directories: [])
        preferences.language = "en"
        let settings = SettingsWindow(preferences: preferences, toolbox: Toolbox(locator: locator, installer: ToolInstaller(locator: locator, releases: GitHubReleases(), isBusy: { false })))
        settings.show()
        let window = try XCTUnwrap(NSApp.windows.first { $0.title == "OtoDrop Settings" })
        defer { window.close() }
        let screen = try XCTUnwrap(window.screen).visibleFrame
        XCTAssertEqual(window.frame.midX, screen.midX, accuracy: 1)
        XCTAssertEqual(window.frame.midY, screen.midY, accuracy: 1)
        preferences.language = "zh-Hant"
        await eventually { window.title == "OtoDrop 設定" }
        XCTAssertEqual(window.title, "OtoDrop 設定")
    }
}
