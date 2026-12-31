import XCTest
@testable import OtoDrop

/// Uses a stand-in for yt-dlp, so nothing here needs the network
@MainActor
final class DownloadTests: XCTestCase {
    private func store(_ script: String) throws -> (DownloadStore, YtDlp) {
        let ytDlp = YtDlp(tools: try fakeTools(self, python: script)), folder = try temporaryFolder(self)
        return (DownloadStore(ytDlp: ytDlp, folder: { folder }), ytDlp)
    }

    func testSuccess() async throws {
        let (store, _) = try store("echo '@T New title'; echo '@P 50% none'; echo '@C'; echo '@F /tmp/a.mp3'")
        store.start(.sample(), DownloadOptions())
        XCTAssertEqual(store.activeCount, 1)
        await eventually { store.activeCount == 0 }
        let job = store.jobs[0]
        XCTAssertEqual(job.state, .done)
        XCTAssertEqual([job.title, job.file], ["New title", "/tmp/a.mp3"])
        XCTAssertEqual(job.progress, 1)
    }

    func testAVideoIsKeptWithoutItsSubtitles() async throws {
        let (store, _) = try store("echo \"WARNING: Unable to download video subtitles for 'en': HTTP Error 429\"; echo '@F /tmp/a.mp4'")
        var video = VideoPreview.sample()
        store.start(video, DownloadOptions(video: true, subtitles: .video))
        await eventually { store.activeCount == 0 }
        video = VideoPreview(url: "https://youtu.be/b", title: "", channel: "", duration: "", coverURL: nil, info: Data(#"{"language":"en","subtitles":{"en":[]}}"#.utf8))
        store.start(video, DownloadOptions(video: true, subtitles: .video))
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.jobs.map(\.state), [.done, .done])
        XCTAssertEqual(store.jobs[0].note, L("Couldn’t get the subtitles"))
        store.start(.sample("https://youtu.be/c"), DownloadOptions(subtitles: .video))
        await eventually { store.activeCount == 0 }
        XCTAssertNil(store.jobs[0].note, "music never has subtitles")
    }

    func testFailureShowsTheReasonAndCanBeRetried() async throws {
        let (store, _) = try store("echo 'ERROR: Video unavailable' >&2; exit 1")
        store.start(.sample(), DownloadOptions())
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.jobs[0].state, .failed("Video unavailable"))
        store.retry(store.jobs[0])
        XCTAssertEqual(store.jobs.count, 1)
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.jobs[0].state, .failed("Video unavailable"))
    }

    /// Counts its runs, and refuses the links that the preview fetched
    private func refusing(_ always: Bool, _ error: String = "unable to download video data: HTTP Error 403: Forbidden") throws -> (script: String, runs: () -> Int) {
        let log = try temporaryFolder(self).appendingPathComponent("runs")
        let refuse = "echo '@P 40% none'; echo 'ERROR: \(error)' >&2; exit 1"
        let script = "echo run >> '\(log.path)'; case \"$*\" in *--load-info-json*) \(refuse);; esac; \(always ? refuse : "echo '@F /tmp/a.mp3'")"
        return (script, { ((try? String(contentsOf: log, encoding: .utf8)) ?? "").split(separator: "\n").count })
    }
    private let previewed = VideoPreview(url: "https://youtu.be/a", title: "", channel: "", duration: "", coverURL: nil, info: Data("{}".utf8))

    func testAnExpiredLinkIsFetchedAgain() async throws {
        let (script, runs) = try refusing(false), (store, _) = try store(script)
        store.start(previewed, DownloadOptions(video: true, subtitles: .video))
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.jobs.map(\.state), [.done])
        XCTAssertEqual(store.jobs[0].note, L("No subtitles"), "still said after the second attempt")
        XCTAssertEqual(store.jobs[0].file, "/tmp/a.mp3")
        XCTAssertEqual(runs(), 2)
    }

    func testARefusedLinkIsTriedOnlyOnceMore() async throws {
        let (script, runs) = try refusing(true), (store, _) = try store(script)
        store.start(previewed, DownloadOptions())
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.jobs[0].state, .failed("unable to download video data: HTTP Error 403: Forbidden"))
        XCTAssertEqual(runs(), 2)
        store.retry(store.jobs[0])   // already uses new links
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(runs(), 3)
    }

    func testOtherErrorsAreNotTriedAgain() async throws {
        let (script, runs) = try refusing(false, "HTTP Error 429: Too Many Requests"), (store, _) = try store(script)
        store.start(previewed, DownloadOptions())
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.jobs[0].state, .failed("HTTP Error 429: Too Many Requests"))
        XCTAssertEqual(runs(), 1)
    }

    func testUsesTheChosenFolderAndNeverCreatesAMissingOne() async throws {
        let first = try temporaryFolder(self).appendingPathComponent("My Music"), missing = first.appendingPathComponent("Unplugged drive")
        try FileManager.default.createDirectory(at: first, withIntermediateDirectories: true)
        var folder = missing
        // Prints the folder that yt-dlp was told to use
        let script = "while [ \"$1\" != -P ]; do shift; done; echo \"@F $2/a.mp3\""
        let store = DownloadStore(ytDlp: YtDlp(tools: try fakeTools(self, python: script)), folder: { folder })
        store.start(.sample(), DownloadOptions())
        await eventually { store.activeCount == 0 }
        guard case .failed(let message) = store.jobs[0].state else { return XCTFail("\(store.jobs[0].state)") }
        XCTAssertTrue(message.contains("Unplugged drive"))
        XCTAssertFalse(missing.isExistingFolder)
        folder = first
        store.retry(store.jobs[0])
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.jobs[0].file, first.path + "/a.mp3")
    }

    func testCancelStopsTheProcess() async throws {
        let marker = try temporaryFolder(self).appendingPathComponent("pid")
        let (store, _) = try store("echo $$ > '\(marker.path)'; echo '@P 10% none'; exec sleep 30")
        store.start(.sample(), DownloadOptions())
        await eventually { store.jobs[0].progress > 0 }
        let process = try XCTUnwrap(Int32(String(contentsOf: marker, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)))
        XCTAssertEqual(kill(process, 0), 0, "running")
        store.cancel(store.jobs[0])
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.activeCount, 0)
        XCTAssertEqual(kill(process, 0), -1, "stopped")
        XCTAssertEqual(store.jobs[0].state, .cancelled)
        store.clearFinished()
        XCTAssertTrue(store.jobs.isEmpty)
    }

    func testSameDownloadIsNotStartedTwice() async throws {
        let (store, _) = try store("exec sleep 30")
        store.start(.sample(), DownloadOptions())
        store.start(.sample(), DownloadOptions())
        store.start(.sample(), DownloadOptions(video: true))
        XCTAssertEqual(store.jobs.count, 2)
        store.stopAll()
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.activeCount, 0)
    }

    func testLargeErrorOutputDoesNotBlock() async throws {
        let (_, ytDlp) = try store("head -c 300000 /dev/zero | tr '\\0' x >&2; echo done")
        let result = try await ytDlp.capture([])
        XCTAssertEqual(result.errors.count, 300_000)
        XCTAssertEqual(String(decoding: result.output, as: UTF8.self), "done\n")
    }

    func testRemovesOnlyItsOwnLeftovers() throws {
        let temporary = try temporaryFolder(self), tools = try fakeTools(self, python: ""), fm = FileManager.default
        for name in ["otodrop-1", "other"] { try writeScript("", to: temporary.appendingPathComponent(name)) }
        for name in ["staging-1", "yt-dlp", "deno", "yt-dlp-2", "yt-dlp-10", "other"] { try writeScript("", to: tools.updates.appendingPathComponent(name)) }
        XCTAssertEqual(tools.ytDlp?.version, "10")
        Leftovers.remove(tools: tools, temporary: temporary)
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: temporary.path), ["other"])
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: tools.updates.path).sorted(), ["other", "yt-dlp-10"])
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: tools.bundled.path).sorted(), ["python", "yt-dlp-1"], "the app itself is never changed")
    }
}

@MainActor
final class PanelModelTests: XCTestCase {
    private final class FakeLoader: PreviewLoading {
        var asked: [String] = []
        func preview(of url: String) async throws -> VideoPreview {
            asked.append(url)
            if url.hasSuffix("slow") { try? await Task.sleep(for: .seconds(1)) }
            if url.hasSuffix("bad") { throw UserError("Bad video") }
            return .sample(url)
        }
    }
    private let loader = FakeLoader()
    private func model(clipboard: String? = nil) -> PanelModel {
        PanelModel(loader: loader, clipboard: { clipboard })
    }

    func testTypingFetchesOnlyOnce() async throws {
        let model = model()
        for link in ["https://youtu.be/a", "https://youtu.be/ab", "https://youtu.be/abc"] { model.text = link }
        await eventually { model.preview != nil }
        XCTAssertEqual(loader.asked, ["https://youtu.be/abc"])
    }

    func testAnOlderFetchNeverReplacesANewerOne() async throws {
        let model = model()
        model.text = "https://youtu.be/slow"
        await eventually { !self.loader.asked.isEmpty }
        model.text = "https://youtu.be/new"
        await eventually { model.preview != nil }
        try await Task.sleep(for: .seconds(1))
        XCTAssertEqual(model.preview?.url, "https://youtu.be/new")
    }

    func testShowsErrorsAndClears() async throws {
        let model = model()
        model.text = "https://youtu.be/bad"
        await eventually { if case .failed = model.fetch { return true }; return false }
        guard case .failed("Bad video") = model.fetch else { return XCTFail("\(model.fetch)") }
        model.text = ""
        guard case .idle = model.fetch else { return XCTFail("\(model.fetch)") }
    }

    func testSearchesOnlyOnRequestAndGoesBackToTheResults() async throws {
        func video(_ id: String, _ title: String, length: String? = "1:05") -> [String: Any] {
            ["videoRenderer": ["videoId": id, "title": ["runs": [["text": title]]], "ownerText": ["runs": [["text": "Channel"]]], "lengthText": length.map { ["simpleText": $0] } as Any]]
        }
        let page = try JSONSerialization.data(withJSONObject: ["contents": ["list": [video("aaaaaaaaaaa", "A"), video("ccccccccccc", "Live", length: nil).filter { _ in true }, video("../../../bb", "X"), video("aaaaaaaaaaa", "A"), ["ad": 1], video("bbbbbbbbbbb", "B")]]].mapValues { $0 } as [String: Any], options: [])
        var sent: [String] = [], status = 200
        let search = VideoSearch { request in
            let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any])
            sent.append(try XCTUnwrap(body["query"] as? String))
            return (page, HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
        }
        let model = PanelModel(loader: loader, search: search, clipboard: { "https://youtu.be/clip" })
        func results() -> [SearchResult]? { if case .results(let list) = model.fetch { return list }; return nil }
        model.text = "  piano\n music "
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(sent, [], "typing sends nothing")
        model.startSearch()
        await eventually { results() != nil }
        XCTAssertEqual(sent, ["piano music"])
        let list = try XCTUnwrap(results())
        XCTAssertEqual(list.map(\.title), ["A", "B"], "each video once, no live streams, nothing odd")
        XCTAssertEqual(list[0].details, "Channel · 1:05")
        model.choose(list[1])
        XCTAssertEqual(model.text, "https://www.youtube.com/watch?v=bbbbbbbbbbb")
        XCTAssertEqual(model.preview?.title, "B", "can be downloaded right away")
        XCTAssertNil(model.preview?.info)
        await eventually { model.preview?.info != nil }
        model.backToResults()
        XCTAssertEqual(results(), list)
        XCTAssertEqual(sent.count, 1, "going back doesn't search again")
        model.choose(list[0]); model.text = "https://youtu.be/other"
        XCTAssertNil(model.chosenFrom, "a new link has nothing to do with the search")
        status = 429
        model.startSearch(for: "from Spotlight")
        model.refresh()
        XCTAssertEqual(model.text, "from Spotlight", "the clipboard doesn't get in the way")
        await eventually { if case .failed = model.fetch { return true }; return false }
        guard case .failed(L("The search didn’t work. Try again.")) = model.fetch else { return XCTFail("\(model.fetch)") }
        XCTAssertEqual(sent.count, 2, "asks once, and doesn't push when YouTube says no")
    }

    func testUsesTheClipboardOncePerLink() throws {
        let model = model(clipboard: "https://youtu.be/clip")
        model.refresh(); XCTAssertEqual(model.text, "https://youtu.be/clip")
        model.text = ""
        model.refresh(); XCTAssertEqual(model.text, "", "a link that was cleared doesn't come back")
        let other = self.model(clipboard: "my password")
        other.refresh(); XCTAssertEqual(other.text, "")
    }
}
