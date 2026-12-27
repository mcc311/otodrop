import XCTest
@testable import OtoDrop

/// Uses a stand-in for yt-dlp, so nothing here needs the network
@MainActor
final class DownloadTests: XCTestCase {
    private func store(_ script: String) throws -> (DownloadStore, YtDlp) {
        let folder = try temporaryFolder(self)
        try writeScript(script, to: folder.appendingPathComponent("yt-dlp"))
        let ytDlp = YtDlp(ToolLocator(support: folder, directories: [folder.path, "/usr/bin", "/bin"]))
        return (DownloadStore(ytDlp: ytDlp, folder: folder), ytDlp)
    }

    func testSuccess() async throws {
        let (store, ytDlp) = try store("echo '@T New title'; echo '@P 50% none'; echo '@C'; echo '@F /tmp/a.mp3'")
        store.start(.sample(), DownloadOptions())
        XCTAssertEqual(store.activeCount, 1)
        await eventually { store.activeCount == 0 }
        let job = store.jobs[0]
        XCTAssertEqual(job.state, .done)
        XCTAssertEqual([job.title, job.file], ["New title", "/tmp/a.mp3"])
        XCTAssertEqual(job.progress, 1)
        XCTAssertFalse(ytDlp.busy)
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

    func testCancelStopsTheProcess() async throws {
        let (store, ytDlp) = try store("echo '@P 10% none'; exec sleep 30")
        store.start(.sample(), DownloadOptions())
        await eventually { store.jobs[0].progress > 0 }
        XCTAssertTrue(ytDlp.busy)
        store.cancel(store.jobs[0])
        await eventually { store.activeCount == 0 }
        XCTAssertEqual(store.activeCount, 0)
        XCTAssertFalse(ytDlp.busy)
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
        let temporary = try temporaryFolder(self), support = try temporaryFolder(self), fm = FileManager.default
        for item in [temporary.appendingPathComponent("otodrop-1"), temporary.appendingPathComponent("other"), support.appendingPathComponent("staging-1"), support.appendingPathComponent("yt-dlp")] {
            try fm.createDirectory(at: item, withIntermediateDirectories: true)
        }
        Leftovers.remove(support: support, temporary: temporary)
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: temporary.path), ["other"])
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: support.path), ["yt-dlp"])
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
    private func model(clipboard: String? = nil) throws -> PanelModel {
        let folder = try temporaryFolder(self)
        for tool in ToolLocator.required { try writeScript("", to: folder.appendingPathComponent(tool)) }
        return PanelModel(locator: ToolLocator(support: folder, directories: [folder.path]), loader: loader, clipboard: { clipboard })
    }

    func testTypingFetchesOnlyOnce() async throws {
        let model = try model()
        for link in ["https://youtu.be/a", "https://youtu.be/ab", "https://youtu.be/abc"] { model.text = link }
        await eventually { model.preview != nil }
        XCTAssertEqual(loader.asked, ["https://youtu.be/abc"])
    }

    func testAnOlderFetchNeverReplacesANewerOne() async throws {
        let model = try model()
        model.text = "https://youtu.be/slow"
        await eventually { !self.loader.asked.isEmpty }
        model.text = "https://youtu.be/new"
        await eventually { model.preview != nil }
        try await Task.sleep(for: .seconds(1))
        XCTAssertEqual(model.preview?.url, "https://youtu.be/new")
    }

    func testShowsErrorsAndClears() async throws {
        let model = try model()
        model.text = "https://youtu.be/bad"
        await eventually { if case .failed = model.fetch { return true }; return false }
        guard case .failed("Bad video") = model.fetch else { return XCTFail("\(model.fetch)") }
        model.text = ""
        guard case .idle = model.fetch else { return XCTFail("\(model.fetch)") }
    }

    func testUsesTheClipboardOncePerLink() throws {
        let model = try model(clipboard: "https://youtu.be/clip")
        model.refresh(); XCTAssertEqual(model.text, "https://youtu.be/clip")
        model.text = ""
        model.refresh(); XCTAssertEqual(model.text, "", "a link that was cleared doesn't come back")
        let other = try self.model(clipboard: "my password")
        other.refresh(); XCTAssertEqual(other.text, "")
    }
}
