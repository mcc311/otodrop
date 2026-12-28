import SwiftUI
import XCTest
@testable import OtoDrop

/// Draws every state of the panel, large, for the demo video. Run: OTODROP_PANELS=<folder> swift test --filter PanelPicturesTests
@MainActor
final class PanelPicturesTests: XCTestCase {
    private final class FrontWindow: NSWindow { override var isKeyWindow: Bool { true } }
    private struct Loader: PreviewLoading {
        let sample: VideoPreview
        func preview(of url: String) async throws -> VideoPreview { try await Task.sleep(for: .seconds(1)); return sample }
    }

    func testDrawPanels() async throws {
        let environment = ProcessInfo.processInfo.environment
        guard let folder = environment["OTODROP_PANELS"].map({ URL(fileURLWithPath: $0) }) else { throw XCTSkip("only on request") }
        let language = environment["OTODROP_LANGUAGE"] ?? "en"
        NSApplication.shared.appearance = NSAppearance(named: environment["OTODROP_DARK"] == nil ? .aqua : .darkAqua)
        Localization.bundle = Bundle(path: project.appendingPathComponent("lang").path)!
        defer { Localization.bundle = .main; Localization.language = "" }
        let data = try await URLSession.shared.data(from: URL(string: "https://i.ytimg.com/vi/aqz-KE-bpKQ/maxresdefault.jpg")!).0, cover = try XCTUnwrap(NSImage(data: data))
        let sample = VideoPreview(url: "https://www.youtube.com/watch?v=aqz-KE-bpKQ", title: "Big Buck Bunny 60fps 4K - Official Blender Foundation Short Film",
                                  channel: "Blender", duration: "10:35", coverURL: nil, info: Data(), cover: cover)

        // Every state of the panel, drawn once, large enough for close-ups
        let preferences = Preferences(defaults: freshDefaults(self)), tools = try fakeTools(self, python: "")
        preferences.language = language
        let model = PanelModel(loader: Loader(sample: sample), clipboard: { nil }), store = DownloadStore(ytDlp: YtDlp(tools: tools), folder: { preferences.folder })
        let updater = Updater(tools: tools, releases: GitHubReleases(repository: ""), appReleases: GitHubReleases(repository: ""), appVersion: "", defaults: freshDefaults(self))
        updater.state = .working   // no checks
        let host = NSHostingView(rootView: Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {})
            .background(Color(nsColor: .windowBackgroundColor)).environment(\.controlActiveState, .key))
        let window = FrontWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.orderBack(nil)
        defer { window.close() }
        func picture(after wait: Int, scale: CGFloat = 6) async throws -> CGImage {
            window.makeFirstResponder(nil)
            try await Task.sleep(for: .milliseconds(wait))
            host.frame.size = host.fittingSize
            host.layoutSubtreeIfNeeded()
            let picture = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(host.bounds.width * scale), pixelsHigh: Int(host.bounds.height * scale), bitsPerSample: 8,
                                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            picture.size = host.bounds.size
            host.cacheDisplay(in: host.bounds, to: picture)
            return try XCTUnwrap(picture.cgImage)
        }
        let empty = try await picture(after: 300)
        model.text = sample.url
        let loading = try await picture(after: 700)
        await eventually { model.preview != nil }
        let ready = try await picture(after: 400)
        model.text = ""
        let job = DownloadJob(sample, DownloadOptions())
        store.jobs = [job]; store.activeCount = 1
        _ = try await picture(after: 500)
        var progress: [CGImage] = []
        for step in 0...25 { job.progress = Double(step) / 25; progress.append(try await picture(after: 60, scale: 4)) }
        job.state = .done; store.activeCount = 0
        let done = try await picture(after: 400)

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let pictures = [("empty", empty), ("loading", loading), ("ready", ready), ("done", done)] + progress.enumerated().map { (String(format: "progress%02d", $0), $1) }
        for (name, picture) in pictures {
            try XCTUnwrap(NSBitmapImageRep(cgImage: picture).representation(using: .png, properties: [:])).write(to: folder.appendingPathComponent(name + ".png"))
        }
        try data.write(to: folder.appendingPathComponent("cover.jpg"))
    }
}
