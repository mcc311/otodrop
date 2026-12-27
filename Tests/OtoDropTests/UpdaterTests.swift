import XCTest
@testable import OtoDrop

/// Installs a stand-in for yt-dlp from a fake release page
@MainActor
final class UpdaterTests: XCTestCase {
    private final class FakeReleases: ReleaseSource {
        var version = "2", tamper = false, offline = false, program = "echo 2", downloads = 0
        func latestVersion() async throws -> String {
            if offline { throw URLError(.notConnectedToInternet) }
            return version
        }
        func file(_ name: String, version: String) async throws -> Data {
            if name == "yt-dlp" { downloads += 1; return Data(program.utf8) }
            let hash = YtDlpUpdater.sha256(Data((tamper ? "something else" : program).utf8))
            return Data("\(String(repeating: "0", count: 64))  yt-dlp.exe\n\(hash)  yt-dlp\n".utf8)
        }
    }
    private let releases = FakeReleases()
    private var tools: Tools!

    private func updater() throws -> YtDlpUpdater {
        tools = try fakeTools(self, python: "exec /bin/sh \"$4\"")
        return YtDlpUpdater(tools: tools, releases: releases, defaults: freshDefaults(self))
    }
    private var downloaded: [String] { ((try? FileManager.default.contentsOfDirectory(atPath: tools.updates.path)) ?? []).sorted() }
    private func assertRefused(_ updater: YtDlpUpdater) {
        guard case .failed = updater.state else { return XCTFail("\(updater.state)") }
        XCTAssertEqual(updater.version, "1")
        XCTAssertEqual(downloaded, [])
    }

    func testUpdatesOnce() async throws {
        let updater = try updater()
        XCTAssertEqual(updater.version, "1")
        await updater.update()
        XCTAssertEqual(updater.state, .upToDate)
        XCTAssertEqual(updater.version, "2")
        XCTAssertEqual(downloaded, ["yt-dlp-2"], "nothing temporary is left")
        await updater.update()
        XCTAssertEqual(releases.downloads, 1, "the same version isn't downloaded again")
    }

    func testNeverGoesBackToAnOlderVersion() async throws {
        let updater = try updater()
        releases.version = "0.9"
        await updater.update()
        XCTAssertEqual(releases.downloads, 0)
        XCTAssertTrue(Tools.isNewer("2026.12.12", than: "2026.9.30") && Tools.isNewer("2026.12.12.1", than: "2026.12.12"))
    }

    func testRefusesATamperedDownload() async throws {
        let updater = try updater()
        releases.tamper = true
        await updater.update()
        assertRefused(updater)
    }

    func testRefusesAVersionThatDoesNotRun() async throws {
        let updater = try updater()
        releases.program = "exit 1"
        await updater.update()
        assertRefused(updater)
    }

    func testCanTryAgainAfterBeingOffline() async throws {
        let updater = try updater()
        releases.offline = true
        await updater.update()
        assertRefused(updater)
        releases.offline = false
        await updater.update()
        XCTAssertEqual(updater.version, "2")
    }

    func testChecksQuietlyOnceADay() async throws {
        let updater = try updater()
        releases.version = "1"
        await updater.updateDaily(now: .now)
        releases.version = "2"
        await updater.updateDaily(now: .now.addingTimeInterval(3600))
        XCTAssertEqual(updater.version, "1")
        await updater.updateDaily(now: .now.addingTimeInterval(90000))
        XCTAssertEqual(updater.version, "2")
        XCTAssertEqual(updater.state, .idle)
    }
}
