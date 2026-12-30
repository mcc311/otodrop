import SwiftUI
import XCTest
@testable import OtoDrop

@MainActor
final class PanelButtonTests: XCTestCase {
    private struct Loader: PreviewLoading {
        func preview(of url: String) async throws -> VideoPreview { .sample() }
    }

    /// Clicks both buttons in a real window
    func testLeftButtonSavesMP3AndRightButtonSavesMP4() async throws {
        _ = NSApplication.shared
        let preferences = Preferences(defaults: freshDefaults(self)), tools = try fakeTools(self, python: "")
        preferences.options = DownloadOptions(height: 720, quality: "192K")
        let model = PanelModel(loader: Loader(), clipboard: { nil }), store = DownloadStore(ytDlp: YtDlp(tools: tools), folder: { FileManager.default.temporaryDirectory })
        let updater = Updater(tools: tools, releases: GitHubReleases(repository: ""), appReleases: GitHubReleases(repository: ""), appVersion: "", defaults: freshDefaults(self))
        updater.state = .working   // no checks
        for (video, x) in [(false, 90.0), (true, 250.0)] {
            store.jobs = []
            model.text = "https://youtu.be/aqz-KE-bpKQ"
            await eventually { model.preview != nil }
            let host = NSHostingView(rootView: Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {}))
            host.frame.size = host.fittingSize
            let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = host
            window.orderBack(nil)
            defer { window.close() }
            try await Task.sleep(for: .milliseconds(300))
            try click(window, x: x, y: 28)   // the buttons are the last thing in the panel
            await eventually { !store.jobs.isEmpty }
            XCTAssertEqual(store.jobs.first?.options, DownloadOptions(video: video, height: 720, quality: "192K"))
            XCTAssertEqual(preferences.options.video, video, "Return repeats the last choice")
            XCTAssertTrue(model.text.isEmpty)
        }
    }

    /// Presses real keys in the panel's own kind of window, with the cursor in the text field
    func testKeysGoFromTheSearchToTheDownload() async throws {
        _ = NSApplication.shared
        let preferences = Preferences(defaults: freshDefaults(self)), tools = try fakeTools(self, python: "")
        let rows = (0..<9).map { ["videoRenderer": ["videoId": "aaaaaaaaaa\($0)", "title": ["simpleText": "Video \($0)"], "lengthText": ["simpleText": "1:00"]]] }
        let page = try JSONSerialization.data(withJSONObject: ["contents": rows])
        let search = VideoSearch { (page, HTTPURLResponse(url: $0.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!) }
        var opened: [URL] = []
        let model = PanelModel(loader: Loader(), search: search, clipboard: { nil }, openPage: { opened.append($0) }), store = DownloadStore(ytDlp: YtDlp(tools: tools), folder: { FileManager.default.temporaryDirectory })
        let updater = Updater(tools: tools, releases: GitHubReleases(repository: ""), appReleases: GitHubReleases(repository: ""), appVersion: "", defaults: freshDefaults(self))
        updater.state = .working   // no checks
        let panel = Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {})
        let window = MenuBarPanel.Window(contentRect: NSRect(x: 0, y: 0, width: 340, height: 600), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: panel)
        window.press = panel.press
        window.orderBack(nil)
        defer { window.close() }
        func press(_ key: MenuBarPanel.Key, _ modifiers: NSEvent.ModifierFlags = [], held: Bool = false) throws {
            window.sendEvent(try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                                            characters: key == .enter ? "\r" : "", charactersIgnoringModifiers: key == .enter ? "\r" : "", isARepeat: held, keyCode: key.rawValue)))
        }
        model.text = "piano"
        model.startSearch()
        await eventually { if case .results = model.fetch { return true }; return false }
        try await Task.sleep(for: .milliseconds(300))
        let field = try XCTUnwrap(textField(in: window.contentView))
        XCTAssertTrue(window.makeFirstResponder(field))
        let editor = try XCTUnwrap(window.firstResponder as? NSTextView)

        try press(.up)
        XCTAssertEqual(model.selected, 0, "stays at the top")
        for _ in 0..<20 { try press(.down) }
        XCTAssertEqual(model.selected, 9, "stays at the bottom, on the button for more")
        try press(.enter)
        XCTAssertEqual(opened, [searchPage("piano")])
        guard case .results = model.fetch else { return XCTFail("the results stay") }
        try press(.up)
        editor.setMarkedText("ㄍ", selectedRange: NSRange(location: 1, length: 0), replacementRange: NSRange(location: NSNotFound, length: 0))
        XCTAssertTrue(editor.hasMarkedText())
        let before = model.selected
        try press(.up)
        XCTAssertEqual(model.selected, before, "the input method keeps its keys")
        editor.unmarkText()
        model.text = "piano"; model.startSearch()
        await eventually { if case .results = model.fetch { return true }; return false }
        XCTAssertEqual(model.selected, 0, "a new search starts at the top")

        try press(.down); try press(.down); try press(.enter)
        XCTAssertEqual(model.preview?.title, "Video 2")
        try press(.enter, held: true)
        XCTAssertTrue(store.jobs.isEmpty, "holding Return doesn't download")
        try press(.escape)
        XCTAssertEqual(model.selected, 2, "back where it was")
        guard case .results = model.fetch else { return XCTFail("\(model.fetch)") }
        try press(.enter); try await Task.sleep(for: .milliseconds(200)); try press(.right)   // the field shows the link by now
        XCTAssertTrue(preferences.options.video)
        try press(.enter, .command)
        XCTAssertEqual(opened.last?.absoluteString, model.preview?.url)
        XCTAssertEqual(opened.count, 2)
        XCTAssertTrue(store.jobs.isEmpty, "opens it, doesn't download it")
        try press(.left); try press(.right, .shift)
        XCTAssertFalse(preferences.options.video, "Shift selects text")
        // Up to YouTube and down again
        try press(.up); try press(.right)
        XCTAssertFalse(preferences.options.video, "right does nothing on the link")
        try press(.enter)
        XCTAssertEqual(opened.count, 3)
        XCTAssertTrue(store.jobs.isEmpty)
        try press(.down)
        XCTAssertFalse(model.youTubeSelected)
        // Left from MP4 to MP3 to the results, and right into the video again
        try press(.right); try press(.left)
        XCTAssertNotNil(model.preview)
        try press(.left)
        guard case .results = model.fetch else { return XCTFail("\(model.fetch)") }
        XCTAssertEqual(model.selected, 2)
        try await Task.sleep(for: .milliseconds(200))
        try press(.right)
        XCTAssertEqual(model.preview?.title, "Video 2")
        try await Task.sleep(for: .milliseconds(200))
        try press(.up); try press(.left)
        guard case .results = model.fetch else { return XCTFail("\(model.fetch)") }
        try await Task.sleep(for: .milliseconds(200))
        for _ in 0..<9 { try press(.down) }
        try press(.right)
        XCTAssertEqual(opened.count, 3, "right doesn't leave the app")
        for _ in 0..<7 { try press(.up) }
        try press(.enter)
        XCTAssertFalse(model.youTubeSelected, "starts on the download")
        try await Task.sleep(for: .milliseconds(200))
        try press(.right); try press(.enter)
        XCTAssertEqual(store.jobs.map(\.options.video), [true])
        XCTAssertTrue(model.text.isEmpty)
    }

    private func textField(in view: NSView?) -> NSTextField? {
        guard let view else { return nil }
        if let field = view as? NSTextField, field.isEditable { return field }
        return view.subviews.lazy.compactMap { self.textField(in: $0) }.first
    }

    func testClearButtonRemovesOnlyFinishedDownloads() async throws {
        _ = NSApplication.shared
        let preferences = Preferences(defaults: freshDefaults(self)), tools = try fakeTools(self, python: "")
        let model = PanelModel(loader: Loader(), clipboard: { nil }), store = DownloadStore(ytDlp: YtDlp(tools: tools), folder: { FileManager.default.temporaryDirectory })
        let updater = Updater(tools: tools, releases: GitHubReleases(repository: ""), appReleases: GitHubReleases(repository: ""), appVersion: "", defaults: freshDefaults(self))
        updater.state = .working   // no checks
        let running = DownloadJob(.sample(), DownloadOptions()), done = DownloadJob(.sample(), DownloadOptions())
        done.state = .done
        store.jobs = [running, done]; store.activeCount = 1
        let host = NSHostingView(rootView: Panel(downloads: store, model: model, preferences: preferences, updater: updater, openSettings: {}))
        host.frame.size = host.fittingSize
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.orderBack(nil)
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(300))
        try click(window, x: 312, y: 14 + 86 + 12 + 7)   // just above the two downloads
        await eventually { store.jobs.count == 1 }
        XCTAssertEqual(store.jobs.map(\.id), [running.id])
    }

    private func click(_ window: NSWindow, x: Double, y: Double) throws {
        for kind in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            window.sendEvent(try XCTUnwrap(NSEvent.mouseEvent(with: kind, location: NSPoint(x: x, y: y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                              windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)))
        }
    }
}
