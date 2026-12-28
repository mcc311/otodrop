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
