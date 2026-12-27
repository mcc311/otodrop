import XCTest
@testable import OtoDrop

/// The real thing on a pretend new Mac: official downloads, YouTube, and only the ffmpeg that ships in the app.
/// Run with: OTODROP_LIVE=1 swift test --filter LiveTests
@MainActor
final class LiveTests: XCTestCase {
    func testSetUpAndDownloadOnANewMac() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["OTODROP_LIVE"] != nil, "needs the network")
        let support = try temporaryFolder(self).appendingPathComponent("Application Support"), folder = try temporaryFolder(self)
        let ffmpeg = project.appendingPathComponent("ffmpeg/out")
        let locator = ToolLocator(support: support, directories: ToolLocator.own(in: support) + [ffmpeg.path, "/usr/bin", "/bin"])
        XCTAssertEqual(locator.missing, ["yt-dlp", "deno"])
        let ytDlp = YtDlp(locator)
        let toolbox = Toolbox(locator: locator, installer: ToolInstaller(locator: locator, releases: GitHubReleases(), isBusy: { ytDlp.busy }), defaults: freshDefaults(self))
        var progress: [Double] = []
        let watch = toolbox.$state.sink { if case .working(let part) = $0 { progress.append(part) } }
        await toolbox.setUp()
        watch.cancel()
        XCTAssertEqual(toolbox.state, .upToDate)
        XCTAssertGreaterThan(progress.count, 5)
        XCTAssertEqual(progress, progress.sorted())
        XCTAssertEqual(locator.missing, [])

        let loader = PreviewLoader(ytDlp: ytDlp), store = DownloadStore(ytDlp: ytDlp, folder: folder)
        let short = try await loader.preview(of: "https://www.youtube.com/watch?v=jNQXAC9IVRw")
        XCTAssertEqual(short.title, "Me at the zoo")
        XCTAssertNotNil(short.cover)
        store.start(short, DownloadOptions())
        store.start(try await loader.preview(of: "https://www.youtube.com/watch?v=aqz-KE-bpKQ"), DownloadOptions(video: true, height: 480))
        await eventually(upTo: 80) { store.activeCount == 0 }
        XCTAssertEqual(store.jobs.map(\.state), [.done, .done])
        let audio = try await probe(store.jobs[1].file, with: ffmpeg), video = try await probe(store.jobs[0].file, with: ffmpeg)
        XCTAssertTrue(audio.contains("mp3") && audio.contains("png"), "MP3 with cover: \(audio)")
        XCTAssertTrue(video.contains("h264") && video.contains("aac") && video.contains("480"), "MP4: \(video)")
        do {
            _ = try await loader.preview(of: "https://www.youtube.com/watch?v=00000000000")
            XCTFail("a missing video should fail")
        } catch { XCTAssertTrue(error is UserError, "\(error)") }
    }

    private func probe(_ file: String?, with ffmpeg: URL) async throws -> String {
        let file = try XCTUnwrap(file), output = Pipe(), process = Process()
        process.executableURL = ffmpeg.appendingPathComponent("ffprobe")
        process.arguments = ["-v", "error", "-show_entries", "stream=codec_name,height", "-of", "csv", file]
        process.standardOutput = output
        try process.run()
        return await inBackground { String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self) }
    }
}
