import XCTest
@testable import OtoDrop

/// Installs small stand-in tools from a fake release page
@MainActor
final class ToolboxTests: XCTestCase {
    private final class FakeReleases: ReleaseSource {
        var version = "1", tamper = false, offline = false, brokenProgram = false, downloads = 0
        let folder: URL
        init(_ folder: URL) { self.folder = folder }

        private func archive(_ file: String) throws -> URL {
            let name = file.hasPrefix("deno") ? "deno" : "yt-dlp_macos", source = folder.appendingPathComponent("\(name)-\(version)")
            try writeScript("echo \(version); exit \(brokenProgram ? 1 : 0)", to: source.appendingPathComponent(name))
            let zip = folder.appendingPathComponent(file)
            try? FileManager.default.removeItem(at: zip)
            let ditto = try Process.run(URL(fileURLWithPath: "/usr/bin/ditto"), arguments: ["-c", "-k", source.path, zip.path])
            ditto.waitUntilExit()
            return zip
        }
        func latestVersion(of repository: String) async throws -> String {
            if offline { throw URLError(.notConnectedToInternet) }
            return version
        }
        func text(_ file: String, version: String, of repository: String) async throws -> String {
            let asset = file == "SHA2-256SUMS" ? "yt-dlp_macos.zip" : String(file.dropLast(".sha256sum".count))
            let hash = try sha256(archive(asset))
            return "\(String(repeating: "0", count: 64))  other.zip\n\(tamper ? String(hash.reversed()) : hash)  \(asset)\n"
        }
        func download(_ file: String, version: String, of repository: String, to target: URL, progress: @escaping (Double) -> Void) async throws {
            downloads += 1
            progress(0.5)
            try FileManager.default.copyItem(at: folder.appendingPathComponent(file), to: target)
            progress(1)
        }
    }
    private var releases: FakeReleases!
    private var locator: ToolLocator!
    private var busy = false

    private func toolbox() throws -> Toolbox {
        let support = try temporaryFolder(self).appendingPathComponent("Application Support")
        releases = FakeReleases(try temporaryFolder(self))
        locator = ToolLocator(support: support, directories: ToolLocator.own(in: support))
        return Toolbox(locator: locator, installer: ToolInstaller(locator: locator, releases: releases, isBusy: { self.busy }), defaults: freshDefaults(self))
    }
    private var installed: [String] { ((try? FileManager.default.contentsOfDirectory(atPath: locator.support.path)) ?? []).sorted() }

    func testSetUpThenUpdate() async throws {
        let toolbox = try toolbox()
        XCTAssertFalse(toolbox.managesYtDlp)
        await toolbox.setUp()
        XCTAssertEqual(toolbox.state, .upToDate)
        XCTAssertEqual(installed, ["deno", "yt-dlp"], "nothing temporary is left")
        XCTAssertEqual(locator.missing, ["ffmpeg"])
        XCTAssertTrue(toolbox.managesYtDlp)
        await toolbox.update()
        XCTAssertEqual(releases.downloads, 2, "the same version isn't downloaded again")
        releases.version = "2"
        await toolbox.update()
        XCTAssertEqual(toolbox.ytDlpVersion, "2")
        XCTAssertEqual(installed, ["deno", "yt-dlp"])
    }

    func testRefusesATamperedDownload() async throws {
        let toolbox = try toolbox()
        releases.tamper = true
        await toolbox.setUp()
        guard case .failed = toolbox.state else { return XCTFail("\(toolbox.state)") }
        XCTAssertEqual(installed, [])
    }

    func testRefusesAProgramThatDoesNotRunAndKeepsTheOldOne() async throws {
        let toolbox = try toolbox()
        await toolbox.setUp()
        releases.version = "2"; releases.brokenProgram = true
        await toolbox.update()
        guard case .failed = toolbox.state else { return XCTFail("\(toolbox.state)") }
        XCTAssertEqual(toolbox.ytDlpVersion, "1")
    }

    func testCanTryAgainAfterBeingOffline() async throws {
        let toolbox = try toolbox()
        releases.offline = true
        await toolbox.setUp()
        guard case .failed = toolbox.state else { return XCTFail("\(toolbox.state)") }
        releases.offline = false
        await toolbox.setUp()
        XCTAssertEqual(toolbox.state, .upToDate)
    }

    func testChecksForUpdatesQuietlyOnceADay() async throws {
        let toolbox = try toolbox()
        await toolbox.updateDaily()
        XCTAssertEqual(releases.downloads, 0, "does nothing for tools it doesn't manage")
        await toolbox.setUp()
        await toolbox.updateDaily(now: .now)
        releases.version = "2"
        await toolbox.updateDaily(now: .now.addingTimeInterval(3600))
        XCTAssertEqual(toolbox.ytDlpVersion, "1")
        await toolbox.updateDaily(now: .now.addingTimeInterval(90000))
        XCTAssertEqual(toolbox.ytDlpVersion, "2")
        XCTAssertEqual(toolbox.state, .idle)
    }

    func testWaitsUntilYtDlpIsNotInUse() async throws {
        let toolbox = try toolbox()
        await toolbox.setUp()
        releases.version = "2"; busy = true
        let update = Task { await toolbox.update() }
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(toolbox.ytDlpVersion, "1")
        busy = false
        await update.value
        XCTAssertEqual(toolbox.ytDlpVersion, "2")
    }
}
