import SwiftUI
import XCTest
@testable import OtoDrop

/// Draws the app in every language. Run with: OTODROP_SCREENSHOTS=<folder> swift test --filter ScreenshotTests
/// The picture is Big Buck Bunny (CC BY 3.0, Blender Foundation).
private let projectVersion = (try? String(contentsOf: project.appendingPathComponent("VERSION"), encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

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
        let tools = try fakeTools(self, python: "")
        try writeScript("", to: tools.updates.appendingPathComponent(Tools.fileName(ofYtDlp: "2026.12.12")))
        let updater = Updater(tools: tools, releases: GitHubReleases(repository: "yt-dlp/yt-dlp"), appReleases: GitHubReleases(repository: "mcc311/otodrop"), appVersion: projectVersion, defaults: freshDefaults(self))

        for language in Localization.languages {
            let preferences = Preferences(defaults: freshDefaults(self))
            preferences.language = language
            let model = PanelModel(loader: Loader(sample: sample), clipboard: { nil })
            model.text = sample.url
            let store = DownloadStore(ytDlp: YtDlp(tools: tools), folder: { preferences.folder })
            await eventually { model.preview != nil }
            let running = DownloadJob(sample, DownloadOptions(video: true)), done = DownloadJob(sample, DownloadOptions())
            running.progress = 0.62; done.state = .done
            store.jobs = [running, done]; store.activeCount = 1
            let left = await draw(Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {}))
            try save(left, to: output.appendingPathComponent("panel.\(language).png"))   // for the website
            if ["en", "zh-Hant", "de"].contains(language) {
                let real = PanelModel(loader: Loader(sample: sample), clipboard: { nil })
                real.text = "big buck bunny"
                let words = await draw(Panel(downloads: store, model: real, preferences: preferences, updater: updater, openSettings: {}))
                real.startSearch()
                await eventually(upTo: 12) { if case .results = real.fetch { return true }; return false }
                real.select(1)
                _ = await draw(Panel(downloads: store, model: real, preferences: preferences, updater: updater, openSettings: {}))
                try save(compose(words, await draw(Panel(downloads: store, model: real, preferences: preferences, updater: updater, openSettings: {}))), to: output.appendingPathComponent("search.\(language).png"))
                real.select(99)
                try save(await draw(Panel(downloads: store, model: real, preferences: preferences, updater: updater, openSettings: {})), to: output.appendingPathComponent("more.\(language).png"))
            }
            if language == "zh-Hant" {
                model.youTubeSelected = true
                try save(await draw(Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {})), to: output.appendingPathComponent("youtube.\(language).png"))
                model.youTubeSelected = false
            }
            preferences.options.video = true
            let right = await draw(SettingsView(preferences: preferences, updater: updater))
            if ["zh-Hant", "de", "ru"].contains(language) {
                preferences.folder = URL(fileURLWithPath: "/Volumes/A drive with quite a long name")
                updater.newAppVersion = "1.10.0"; updater.canInstall = true
                defer { updater.newAppVersion = nil; updater.state = .idle }
                try save(await draw(Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {})), to: output.appendingPathComponent("update.\(language).png"))
                try save(await draw(HStack(spacing: 20) {
                    ForEach([false, true], id: \.self) { Image(nsImage: menuBarIcon(dot: $0)) }
                }.padding(10)), to: output.appendingPathComponent("icon.png"))
                try save(await draw(SettingsView(preferences: preferences, updater: updater)), to: output.appendingPathComponent("missing.\(language).png"))
                updater.canInstall = false; updater.state = .failed(GitHubReleases.failure.message)
                try save(compose(await draw(Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {})),
                                 await draw(SettingsView(preferences: preferences, updater: updater))), to: output.appendingPathComponent("failed.\(language).png"))
            }
            try save(compose(left, right), to: output.appendingPathComponent(language == "en" ? "screenshot.png" : "screenshot.\(language).png"))
        }
    }

    /// The pictures in the guides on the website
    func testDrawGuidePictures() async throws {
        guard let path = ProcessInfo.processInfo.environment["OTODROP_SCREENSHOTS"] else { throw XCTSkip("only on request") }
        let output = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        NSApplication.shared.appearance = NSAppearance(named: .aqua)
        Localization.bundle = Bundle(path: project.appendingPathComponent("lang").path)!
        defer { Localization.bundle = .main; Localization.language = "" }
        let image = try await NSImage(data: URLSession.shared.data(from: URL(string: "https://i.ytimg.com/vi/aqz-KE-bpKQ/mqdefault.jpg")!).0)
        let sample = VideoPreview(url: "https://www.youtube.com/watch?v=aqz-KE-bpKQ", title: "Big Buck Bunny 60fps 4K - Official Blender Foundation Short Film",
                                  channel: "Blender", duration: "10:35", coverURL: nil, info: Data(), cover: image)
        let tools = try fakeTools(self, python: ""), store = DownloadStore(ytDlp: YtDlp(tools: tools), folder: { output })
        let updater = Updater(tools: tools, releases: GitHubReleases(repository: "yt-dlp/yt-dlp"), appReleases: GitHubReleases(repository: "mcc311/otodrop"), appVersion: projectVersion, defaults: freshDefaults(self))
        let downloads = try temporaryFolder(self).appendingPathComponent("Downloads")
        try FileManager.default.createDirectory(at: downloads, withIntermediateDirectories: true)
        for language in ["en", "zh-Hant"] {
            let preferences = Preferences(defaults: freshDefaults(self))
            preferences.language = language
            preferences.options.subtitles = .video
            if language == "en" { preferences.folder = downloads }   // the real one has a name in the Mac's language
            try save(await draw(SettingsView(preferences: preferences, updater: updater)), to: output.appendingPathComponent("subtitles.\(language).png"))
            let failed = DownloadJob(sample, DownloadOptions())
            failed.state = .failed("unable to download video data: HTTP Error 403: Forbidden")
            try save(await draw(JobRow(job: failed, downloads: store).padding(14).frame(width: 340)), to: output.appendingPathComponent("failed-download.\(language).png"))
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
        let preferences = Preferences(defaults: freshDefaults(self))
        preferences.language = "en"
        let settings = SettingsWindow(preferences: preferences, updater: Updater(tools: try fakeTools(self, python: ""), releases: GitHubReleases(repository: "yt-dlp/yt-dlp"), appReleases: GitHubReleases(repository: "mcc311/otodrop"), appVersion: projectVersion))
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
