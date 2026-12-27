import XCTest
@testable import OtoDrop

final class ModelTests: XCTestCase {
    func testAcceptsOnlyYouTubeLinks() {
        for link in ["https://www.youtube.com/watch?v=a", "http://youtu.be/a", " https://music.youtube.com/watch?v=a\n", "https://m.youtube.com/shorts/a"] {
            XCTAssertNotNil(youtubeURL(link), link)
        }
        for text in ["", "hello", "https://youtube.com", "https://notyoutube.com/a", "https://youtube.com.evil.com/a", "file:///youtube.com/a", "https://youtu.be/a b", "--exec youtu.be/a"] {
            XCTAssertNil(youtubeURL(text), text)
        }
    }

    func testReadsVideoInformation() throws {
        let info = Data(#"{"id":"abc","title":"T","uploader":"U","duration":3725.4}"#.utf8)
        let preview = try VideoPreview(info: info, url: "u")
        XCTAssertEqual([preview.title, preview.channel, preview.duration], ["T", "U", "1:02:05"])
        XCTAssertEqual(preview.coverURL?.absoluteString, "https://i.ytimg.com/vi/abc/mqdefault.jpg")
        XCTAssertEqual(VideoPreview.clock(0), "")
        XCTAssertEqual(VideoPreview.clock(65), "1:05")
    }

    func testRejectsPlaylistsLiveStreamsAndNonsense() {
        for info in [#"{"_type":"playlist"}"#, #"{"is_live":true}"#, "nonsense"] {
            XCTAssertThrowsError(try VideoPreview(info: Data(info.utf8), url: "u")) { XCTAssertTrue($0 is UserError) }
        }
    }

    func testDownloadCommand() {
        let folder = URL(fileURLWithPath: "/d"), temporary = URL(fileURLWithPath: "/t")
        let audio = YtDlpCommand.download("URL", DownloadOptions(quality: "192K"), to: folder, temporary: temporary, info: nil)
        XCTAssertEqual(audio.suffix(2), ["--", "URL"], "the link can never be read as an option")
        XCTAssertTrue(audio.contains("192K") && audio.contains("mp3") && audio.contains("temp:/t"))
        let video = YtDlpCommand.download("URL", DownloadOptions(video: true, height: 720), to: folder, temporary: temporary, info: URL(fileURLWithPath: "/i.json"))
        XCTAssertEqual(video.suffix(2), ["--load-info-json", "/i.json"])
        XCTAssertTrue(video.contains("res:720,fps,vcodec:h264,acodec:aac"))
        XCTAssertTrue(YtDlpCommand.format(DownloadOptions(video: true, height: 0)).contains("res,fps,vcodec:h264,acodec:aac"))
    }

    func testReadsProgressLines() {
        XCTAssertEqual(YtDlpEvent(line: "@P  42.5% avc1"), .progress(0.425, soundOnly: false))
        XCTAssertEqual(YtDlpEvent(line: "@P 100% none"), .progress(1, soundOnly: true))
        XCTAssertEqual(YtDlpEvent(line: "@T A title"), .title("A title"))
        XCTAssertEqual(YtDlpEvent(line: "@F /a b.mp3"), .file("/a b.mp3"))
        XCTAssertEqual(YtDlpEvent(line: "@C"), .converting)
        XCTAssertEqual(YtDlpEvent(line: "ERROR: Video unavailable"), .error("Video unavailable"))
        XCTAssertNil(YtDlpEvent(line: "[info] something"))
        XCTAssertNil(YtDlpEvent(line: "@P N/A none"))
    }

    @MainActor func testVideoProgressCoversPictureThenSound() {
        let job = DownloadJob(.sample(), DownloadOptions(video: true))
        job.apply(.progress(1, soundOnly: false)); XCTAssertEqual(job.progress, 0.9, accuracy: 0.001)
        job.apply(.progress(0.5, soundOnly: true)); XCTAssertEqual(job.progress, 0.95, accuracy: 0.001)
        job.state = .cancelled
        job.apply(.converting); XCTAssertEqual(job.state, .cancelled, "late output doesn't revive a cancelled download")
    }

    @MainActor func testPreferencesAreSavedAndChecked() {
        let defaults = freshDefaults(self)
        let preferences = Preferences(defaults: defaults)
        preferences.options = DownloadOptions(video: true, height: 720, quality: "128K")
        XCTAssertEqual(Preferences(defaults: defaults).options, preferences.options)
        XCTAssertEqual(preferences.folder.lastPathComponent, "Downloads")
        preferences.folder = URL(fileURLWithPath: "/Volumes/My Drive/音樂")
        XCTAssertEqual(Preferences(defaults: defaults).folder.path, "/Volumes/My Drive/音樂")
        defaults.set(999, forKey: "height")
        XCTAssertEqual(Preferences(defaults: defaults).options.height, 1080)
    }
}
