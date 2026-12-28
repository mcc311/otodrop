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
            if name == "OtoDrop.dmg" { downloads += 1; return Data("app \(version)".utf8) }
            if name == "yt-dlp" { downloads += 1; return Data(program.utf8) }
            let hash = Updater.sha256(Data((tamper ? "something else" : program).utf8))
            return Data("\(String(repeating: "0", count: 64))  yt-dlp.exe\n\(hash)  yt-dlp\n".utf8)
        }
    }
    @MainActor private final class FakeInstaller: AppInstalling {
        var canInstall = true, fails = false, installed: [String] = [], relaunched = false
        func install(_ diskImage: Data, version: String) async throws {
            if fails { throw GitHubReleases.failure }
            installed.append(String(decoding: diskImage, as: UTF8.self) + " as " + version)
        }
        func relaunch() { relaunched = true }
    }
    private let installer = FakeInstaller()
    private var downloading = false
    private let releases = FakeReleases(), appReleases = FakeReleases()
    private var tools: Tools!

    private func updater() throws -> Updater {
        appReleases.version = "v1.9.0"
        tools = try fakeTools(self, python: "exec /bin/sh \"$4\"")
        return Updater(tools: tools, releases: releases, appReleases: appReleases, appVersion: "1.9.0",
                       installer: installer, isDownloading: { [unowned self] in downloading }, defaults: freshDefaults(self))
    }
    private var downloaded: [String] { ((try? FileManager.default.contentsOfDirectory(atPath: tools.updates.path)) ?? []).sorted() }
    private func assertRefused(_ updater: Updater) {
        guard case .failed = updater.state else { return XCTFail("\(updater.state)") }
        XCTAssertEqual(updater.ytDlpVersion, "1")
        XCTAssertEqual(downloaded, [])
    }

    func testUpdatesOnce() async throws {
        let updater = try updater()
        XCTAssertEqual(updater.ytDlpVersion, "1")
        await updater.update()
        XCTAssertEqual(updater.state, .upToDate)
        XCTAssertEqual(updater.ytDlpVersion, "2")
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
        XCTAssertEqual(updater.ytDlpVersion, "2")
    }

    func testChecksQuietlyAtLaunchAndOnceADay() async throws {
        let updater = try updater()
        releases.version = "1"
        await updater.updateQuietly(now: .now)
        releases.version = "2"
        await updater.updateQuietly(now: .now.addingTimeInterval(3600))
        XCTAssertEqual(updater.ytDlpVersion, "1")
        await updater.updateQuietly(now: .now.addingTimeInterval(90000))
        XCTAssertEqual(updater.ytDlpVersion, "2")
        releases.version = "3"; releases.program = "echo 3"
        await updater.updateQuietly(atLaunch: true, now: .now.addingTimeInterval(90001))
        XCTAssertEqual(updater.ytDlpVersion, "3")
        XCTAssertEqual(updater.state, .idle)
    }

    func testTellsAboutANewerAppButDoesNotInstallItUnasked() async throws {
        let updater = try updater()
        await updater.update()
        XCTAssertNil(updater.newAppVersion, "same version")
        appReleases.version = "v1.10.0"
        await updater.updateQuietly()
        XCTAssertEqual(updater.newAppVersion, "1.10.0")
        XCTAssertEqual(appReleases.downloads, 0)
    }

    func testQuietCheckTriesAgainAfterBeingOffline() async throws {
        let updater = try updater()
        appReleases.offline = true
        await updater.updateQuietly(atLaunch: true)
        XCTAssertEqual(updater.state, .idle, "doesn't report the problem")
        appReleases.offline = false
        await updater.updateQuietly()
        XCTAssertEqual(updater.ytDlpVersion, "2")
    }

    func testAProblemWithYtDlpDoesNotHideANewApp() async throws {
        let updater = try updater()
        releases.program = "exit 1"
        appReleases.version = "v2.0"
        await updater.update()
        assertRefused(updater)
        XCTAssertEqual(updater.newAppVersion, "2.0")
    }

    func testInstallsANewerAppAfterDownloadsFinish() async throws {
        let updater = try updater()
        await updater.installApp()
        XCTAssertEqual(appReleases.downloads, 0, "nothing newer is known")
        appReleases.version = "v1.10.0"
        await updater.update()
        XCTAssertTrue(updater.canInstall)
        downloading = true
        let update = Task { await updater.installApp() }
        await eventually { appReleases.downloads == 1 }
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertEqual(installer.installed, [], "waits for the download")
        XCTAssertEqual(updater.state, .installing)
        downloading = false
        await update.value
        XCTAssertEqual(installer.installed, ["app v1.10.0 as 1.10.0"])
        XCTAssertTrue(installer.relaunched)
    }

    func testOffersTheWebsiteWhenInstallingFails() async throws {
        let updater = try updater()
        appReleases.version = "v1.10.0"
        installer.fails = true
        await updater.update()
        await updater.installApp()
        guard case .failed = updater.state else { return XCTFail("\(updater.state)") }
        XCTAssertFalse(updater.canInstall)
        XCTAssertFalse(installer.relaunched)
        XCTAssertEqual(updater.newAppVersion, "1.10.0")
    }
}
