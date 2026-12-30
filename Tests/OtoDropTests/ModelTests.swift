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

    func testSearchOpensYouTubesOwnPage() {
        XCTAssertEqual(searchWords("  piano\n music "), "piano music")
        for link in ["https://a.com/b", "www.youtube.com", " "] { XCTAssertNil(searchWords(link), link) }
        XCTAssertEqual(searchPage("鋼琴 a&b=c+d").absoluteString, "https://www.youtube.com/results?search_query=%E9%8B%BC%E7%90%B4%20a%26b%3Dc%2Bd")
    }

    func testChoosesOneTrackInTheLanguageSpoken() {
        func chosen(_ json: String) -> Subtitles? { Subtitles(info: Data(json.utf8)) }
        let automatic = #""automatic_captions":{"ab":[],"en":[],"ja":[],"ja-orig":[]}"#
        XCTAssertEqual(chosen(#"{"language":"ja","subtitles":{"en":[],"ja":[],"zh-Hant":[]},\#(automatic)}"#), Subtitles(track: "ja", automatic: false))
        XCTAssertEqual(chosen(#"{"language":"ja","subtitles":{"en":[]},\#(automatic)}"#), Subtitles(track: "ja-orig", automatic: true), "a translation is not the original")
        XCTAssertEqual(chosen(#"{"subtitles":{},\#(automatic)}"#), Subtitles(track: "ja-orig", automatic: true))
        XCTAssertEqual(chosen(#"{"language":"zh-TW","subtitles":{"zh-Hans":[],"zh-Hant":[]}}"#)?.track, "zh-Hant")
        XCTAssertEqual(chosen(#"{"language":"en-US","subtitles":{"de":[],"en-GB":[]}}"#)?.track, "en-GB")
        XCTAssertEqual(chosen(#"{"language":null,"subtitles":{"de":[],"en":[]}}"#)?.track, "en")
        XCTAssertEqual(chosen(#"{"language":null,"subtitles":{"de":[],"live_chat":[]}}"#)?.track, "de")
        for none in ["{}", "nonsense", #"{"language":"ja","subtitles":{"en":[]}}"#, #"{"subtitles":{".*":[]}}"#] { XCTAssertNil(chosen(none), none) }
    }

    func testSubtitleCommand() {
        let folder = URL(fileURLWithPath: "/d"), temporary = URL(fileURLWithPath: "/t")
        func command(_ place: Subtitles.Place, automatic: Bool = false) -> [String] {
            YtDlpCommand.download("URL", DownloadOptions(video: true, subtitles: place), to: folder, temporary: temporary, info: nil, subtitles: Subtitles(track: "ja", automatic: automatic))
        }
        XCTAssertFalse(command(.off).contains { $0.contains("sub") })
        XCTAssertTrue(command(.video).contains("--embed-subs") && command(.video).contains("subtitle:/t"), "only the copy inside the video stays")
        XCTAssertFalse(command(.file).contains("--embed-subs") || command(.file).contains("subtitle:/t"))
        XCTAssertTrue(command(.file).contains("--write-subs") && command(.file, automatic: true).contains("--write-auto-subs"))
        XCTAssertEqual(command(.file).suffix(2), ["--", "URL"])
    }

    func testReadsProgressLines() {
        XCTAssertEqual(YtDlpEvent(line: "@P  42.5% avc1"), .progress(0.425, soundOnly: false))
        XCTAssertEqual(YtDlpEvent(line: "@P 100% none"), .progress(1, soundOnly: true))
        XCTAssertEqual(YtDlpEvent(line: "@T A title"), .title("A title"))
        XCTAssertEqual(YtDlpEvent(line: "@F /a b.mp3"), .file("/a b.mp3"))
        XCTAssertEqual(YtDlpEvent(line: "@C"), .converting)
        XCTAssertEqual(YtDlpEvent(line: "ERROR: Video unavailable"), .error("Video unavailable"))
        XCTAssertEqual(YtDlpEvent(line: "WARNING: Unable to download video subtitles for 'en': HTTP Error 429"), .subtitlesFailed)
        XCTAssertNil(YtDlpEvent(line: "WARNING: something else"))
        XCTAssertNil(YtDlpEvent(line: "[info] something"))
        XCTAssertNil(YtDlpEvent(line: "@P N/A none"))
        XCTAssertNil(YtDlpEvent(line: "@P 100% NA"), "subtitles don't move the progress bar")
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
        preferences.options = DownloadOptions(video: true, height: 720, quality: "128K", subtitles: .file)
        XCTAssertEqual(Preferences(defaults: defaults).options, preferences.options)
        XCTAssertEqual(preferences.folder.lastPathComponent, "Downloads")
        preferences.folder = URL(fileURLWithPath: "/Volumes/My Drive/音樂")
        XCTAssertEqual(Preferences(defaults: defaults).folder.path, "/Volumes/My Drive/音樂")
        defaults.set(999, forKey: "height")
        XCTAssertEqual(Preferences(defaults: defaults).options.height, 1080)
    }
}
