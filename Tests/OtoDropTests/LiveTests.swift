import XCTest
@testable import OtoDrop

/// The real thing: YouTube and yt-dlp's release page, using only the programs that ship in the app.
/// Run with: OTODROP_LIVE=1 swift test --filter LiveTests (after tools/build.sh)
@MainActor
final class LiveTests: XCTestCase {
    /// OTODROP_TOOLS tests the copies inside a finished app
    private let bundled = ProcessInfo.processInfo.environment["OTODROP_TOOLS"].map(URL.init(fileURLWithPath:)) ?? project.appendingPathComponent("tools/out")
    override func setUp() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["OTODROP_LIVE"] != nil, "needs the network")
    }

    func testUpdatesFromTheOfficialRelease() async throws {
        let folder = try temporaryFolder(self), fm = FileManager.default
        let old = Tools(bundled: folder.appendingPathComponent("tools"), updates: folder.appendingPathComponent("updates"))
        try fm.createDirectory(at: old.bundled, withIntermediateDirectories: true)
        try fm.createSymbolicLink(at: old.bundled.appendingPathComponent("python"), withDestinationURL: bundled.appendingPathComponent("python"))
        let updater = Updater(tools: old, releases: GitHubReleases(repository: "yt-dlp/yt-dlp"), appReleases: GitHubReleases(repository: "mcc311/otodrop"), appVersion: "1.0.0", defaults: freshDefaults(self))
        await updater.update()
        XCTAssertEqual(updater.state, .upToDate)
        XCTAssertTrue(Tools.isNewer(try XCTUnwrap(updater.newAppVersion), than: "1.1"))
        XCTAssertTrue(updater.ytDlpVersion.hasPrefix("20"), updater.ytDlpVersion)
    }

    func testDownloadsAudioAndVideo() async throws {
        let folder = try temporaryFolder(self), ytDlp = YtDlp(tools: Tools(bundled: bundled, updates: folder.appendingPathComponent("updates")))
        let loader = PreviewLoader(ytDlp: ytDlp), store = DownloadStore(ytDlp: ytDlp, folder: { folder })
        let short = try await loader.preview(of: "https://www.youtube.com/watch?v=jNQXAC9IVRw")
        XCTAssertEqual(short.title, "Me at the zoo")
        XCTAssertNotNil(short.cover)
        store.start(short, DownloadOptions())
        store.start(try await loader.preview(of: "https://www.youtube.com/watch?v=aqz-KE-bpKQ"), DownloadOptions(video: true, height: 480))
        await eventually(upTo: 80) { store.activeCount == 0 }
        XCTAssertEqual(store.jobs.map(\.state), [.done, .done])
        let audio = try await probe(store.jobs[1].file, with: bundled), video = try await probe(store.jobs[0].file, with: bundled)
        XCTAssertTrue(audio.contains("mp3") && audio.contains("png"), "MP3 with cover: \(audio)")
        XCTAssertTrue(video.contains("h264") && video.contains("aac") && video.contains("480") && video.contains("png"), "MP4 with cover: \(video)")
        do {
            _ = try await loader.preview(of: "https://www.youtube.com/watch?v=00000000000")
            XCTFail("a missing video should fail")
        } catch { XCTAssertTrue(error is UserError, "\(error)") }
    }

    /// Changes the links in what the preview fetched, so YouTube refuses them like expired ones
    func testRecoversFromRefusedLinks() async throws {
        let folder = try temporaryFolder(self), ytDlp = YtDlp(tools: Tools(bundled: bundled, updates: folder.appendingPathComponent("updates")))
        let fresh = try await PreviewLoader(ytDlp: ytDlp).preview(of: "https://www.youtube.com/watch?v=jNQXAC9IVRw")
        let text = String(decoding: try XCTUnwrap(fresh.info), as: UTF8.self)
        let old = text.replacingOccurrences(of: #"([?&/]expire[=/])\d+"#, with: "$11700000000", options: .regularExpression)
        XCTAssertNotEqual(old, text)
        let info = folder.appendingPathComponent("old.json")
        try Data(old.utf8).write(to: info)
        var lines: [String] = []
        let status = try await ytDlp.stream(YtDlpCommand.download(fresh.url, DownloadOptions(), to: folder, temporary: folder, info: info)) { lines.append($0) }
        print("REFUSED \(status) \(lines.filter { $0.contains("ERROR") || $0.contains("WARNING") })")
        XCTAssertNotEqual(status, 0)
        XCTAssertTrue(lines.contains { $0.hasPrefix("ERROR") && $0.contains("HTTP Error 403") })
        let store = DownloadStore(ytDlp: ytDlp, folder: { folder })
        store.start(VideoPreview(url: fresh.url, title: fresh.title, channel: "", duration: "", coverURL: nil, info: Data(old.utf8)), DownloadOptions())
        await eventually(upTo: 60) { store.activeCount == 0 }
        XCTAssertEqual(store.jobs[0].state, .done)
        XCTAssertNotNil(store.jobs[0].file)
    }

    func testSearches() async throws {
        for words in ["鋼琴 音樂", "big buck bunny", "how to tie a tie"] {
            let start = Date(), results = try await VideoSearch().videos(for: words)
            print("SEARCH \(results.count) results in \(Date().timeIntervalSince(start)) s, first: \(results.first?.details ?? "")")
            XCTAssertGreaterThan(results.count, 4)
            XCTAssertTrue(results.allSatisfy { !$0.title.isEmpty && !$0.channel.isEmpty })
            let cover = await loadCover(results[0].coverURL)
            XCTAssertNotNil(cover)
        }
    }

    /// Pressing MP3 before the video information is there
    func testDownloadsRightFromTheSearch() async throws {
        let folder = try temporaryFolder(self), ytDlp = YtDlp(tools: Tools(bundled: bundled, updates: folder.appendingPathComponent("updates")))
        let results = try await VideoSearch().videos(for: "me at the zoo jawed")
        let result = try XCTUnwrap(results.first { $0.id == "jNQXAC9IVRw" })
        let store = DownloadStore(ytDlp: ytDlp, folder: { folder })
        let start = Date()
        store.start(VideoPreview(result), DownloadOptions())
        await eventually(upTo: 60) { store.activeCount == 0 }
        print("DIRECT \(store.jobs[0].state) in \(Date().timeIntervalSince(start)) s")
        XCTAssertEqual(store.jobs[0].state, .done)
        XCTAssertNotNil(store.jobs[0].file)
    }

    func testDownloadsSubtitles() async throws {
        let folder = try temporaryFolder(self), ytDlp = YtDlp(tools: Tools(bundled: bundled, updates: folder.appendingPathComponent("updates")))
        let store = DownloadStore(ytDlp: ytDlp, folder: { folder }), loader = PreviewLoader(ytDlp: ytDlp)
        let uploaded = try await loader.preview(of: "https://www.youtube.com/watch?v=jNQXAC9IVRw"), automatic = try await loader.preview(of: "https://www.youtube.com/watch?v=nAchMctX4YA")
        store.start(uploaded, DownloadOptions(video: true, height: 480, subtitles: .video))
        store.start(automatic, DownloadOptions(video: true, height: 480, subtitles: .file))
        await eventually(upTo: 200) { store.activeCount == 0 }
        XCTAssertEqual(store.jobs.map(\.state), [.done, .done]); XCTAssertEqual(store.jobs.map(\.note), [nil, nil])
        let inside = try await probe(store.jobs[1].file, with: bundled), files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        XCTAssertTrue(inside.contains("mov_text") && inside.contains("h264") && inside.contains("png"), inside)
        XCTAssertEqual(files.filter { $0.hasSuffix(".srt") }.count, 1, "\(files)")
        let file = folder.appendingPathComponent(try XCTUnwrap(files.first { $0.hasSuffix(".srt") }))
        XCTAssertTrue(try String(contentsOf: file, encoding: .utf8).contains(" --> "))
        if let keep = ProcessInfo.processInfo.environment["OTODROP_KEEP"] { try FileManager.default.copyItem(atPath: folder.path, toPath: keep) }
    }

    /// Updates a copy of the signed app at OTODROP_APP to the latest public version
    func testReplacesASignedAppWithThePublicVersion() async throws {
        guard let path = ProcessInfo.processInfo.environment["OTODROP_APP"] else { throw XCTSkip("needs OTODROP_APP") }
        let app = try temporaryFolder(self).appendingPathComponent("OtoDrop.app"), releases = GitHubReleases(repository: "mcc311/otodrop")
        try FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: app)
        let installer = AppInstaller(app: app), latest = try await releases.latestVersion()
        XCTAssertTrue(installer.canInstall)
        try await installer.install(try await releases.file("OtoDrop.dmg", version: latest), version: String(latest.dropFirst()))
        let information = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
        XCTAssertEqual(information?["CFBundleShortVersionString"] as? String, String(latest.dropFirst()))
        XCTAssertTrue(AppInstaller(app: app).canInstall, "still signed by the developer")
    }

    private func probe(_ file: String?, with tools: URL) async throws -> String {
        let file = try XCTUnwrap(file), output = Pipe(), process = Process()
        process.executableURL = tools.appendingPathComponent("ffprobe")
        process.arguments = ["-v", "error", "-show_entries", "stream=codec_name,height", "-of", "csv", file]
        process.standardOutput = output
        try process.run()
        return await inBackground { String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self) }
    }
}
