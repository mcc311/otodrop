import XCTest
@testable import OtoDrop

/// Replaces a small stand-in app from a real disk image
@MainActor
final class AppInstallerTests: XCTestCase {
    private var folder: URL!, installed: URL!
    private let requirement = "identifier \"test.otodrop\""

    override func setUp() async throws {
        folder = try temporaryFolder(self)
        installed = folder.appendingPathComponent("Applications/OtoDrop.app")
        try makeApp(at: installed, version: "1.0")
    }

    func testReplacesTheApp() async throws {
        let installer = AppInstaller(app: installed, requirement: requirement)
        XCTAssertTrue(installer.canInstall)
        try await installer.install(try diskImage(version: "2.0"), version: "2.0")
        XCTAssertEqual(version, "2.0")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: installed.deletingLastPathComponent().path), ["OtoDrop.app"])
    }

    func testRefusesAChangedApp() async throws {
        try await assertRefused(try diskImage(version: "2.0") { app in
            try "changed".write(to: app.appendingPathComponent("Contents/Resources/file"), atomically: true, encoding: .utf8)
        })
    }
    func testRefusesAnotherApp() async throws { try await assertRefused(try diskImage(version: "2.0", identifier: "someone.else")) }
    func testRefusesAnotherVersion() async throws { try await assertRefused(try diskImage(version: "0.9")) }
    func testRefusesADamagedDownload() async throws { try await assertRefused(Data("not a disk image".utf8)) }

    /// Before a release: OTODROP_UPDATE_FROM=<published app> OTODROP_UPDATE_TO=<new signed disk image> OTODROP_UPDATE_VERSION=<new version>
    func testUpdatesThePublishedApp() async throws {
        let environment = ProcessInfo.processInfo.environment
        guard let old = environment["OTODROP_UPDATE_FROM"], let new = environment["OTODROP_UPDATE_TO"], let expected = environment["OTODROP_UPDATE_VERSION"] else { throw XCTSkip("only on request") }
        try FileManager.default.removeItem(at: installed)
        try FileManager.default.copyItem(atPath: old, toPath: installed.path)
        XCTAssertNotEqual(version, expected)
        let installer = AppInstaller(app: installed)
        XCTAssertTrue(installer.canInstall)
        try await installer.install(try Data(contentsOf: URL(fileURLWithPath: new)), version: expected)
        XCTAssertEqual(version, expected)
        try run("/usr/bin/codesign", "--verify", "--deep", "--strict", installed.path)
        try run("/usr/sbin/spctl", "--assess", "--type", "execute", installed.path)
    }

    func testABuildWithoutADeveloperSignatureCannotReplaceItself() async throws {
        XCTAssertFalse(AppInstaller(app: installed).canInstall)
    }
    func testNeedsWriteAccess() async throws {
        let parent = installed.deletingLastPathComponent().path
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: parent)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: parent) }
        XCTAssertFalse(AppInstaller(app: installed, requirement: requirement).canInstall)
    }

    private var version: String? { NSDictionary(contentsOf: installed.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String }

    private func assertRefused(_ image: Data) async throws {
        do {
            try await AppInstaller(app: installed, requirement: requirement).install(image, version: "2.0")
            XCTFail("should be refused")
        } catch { XCTAssertTrue(error is UserError, "\(error)") }
        XCTAssertEqual(version, "1.0", "the old version stays")
    }

    private func makeApp(at app: URL, version: String, identifier: String = "test.otodrop") throws {
        let fm = FileManager.default, contents = app.appendingPathComponent("Contents")
        for name in ["MacOS", "Resources"] { try fm.createDirectory(at: contents.appendingPathComponent(name), withIntermediateDirectories: true) }
        try fm.copyItem(atPath: "/usr/bin/true", toPath: contents.appendingPathComponent("MacOS/OtoDrop").path)
        try "original".write(to: contents.appendingPathComponent("Resources/file"), atomically: true, encoding: .utf8)
        try (["CFBundleIdentifier": identifier, "CFBundleExecutable": "OtoDrop", "CFBundlePackageType": "APPL", "CFBundleShortVersionString": version] as NSDictionary)
            .write(to: contents.appendingPathComponent("Info.plist"))
        try run("/usr/bin/codesign", "--force", "--sign", "-", app.path)
    }

    private func diskImage(version: String, identifier: String = "test.otodrop", change: (URL) throws -> Void = { _ in }) throws -> Data {
        let disk = folder.appendingPathComponent("disk"), app = disk.appendingPathComponent("OtoDrop.app"), image = folder.appendingPathComponent("new.dmg")
        try makeApp(at: app, version: version, identifier: identifier)
        try change(app)
        try run("/usr/bin/hdiutil", "create", "-quiet", "-srcfolder", disk.path, "-fs", "HFS+", image.path)
        return try Data(contentsOf: image)
    }

    private func run(_ program: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: program)
        process.arguments = arguments
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        XCTAssertEqual(process.terminationStatus, 0, program)
    }
}
