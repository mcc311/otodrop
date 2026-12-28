import AppKit
import Security

/// Replaces the app with a newer version
@MainActor
protocol AppInstalling {
    /// False when the app can't replace itself, for example without write access or in a build that isn't signed by a developer
    var canInstall: Bool { get }
    func install(_ diskImage: Data, version: String) async throws
    func relaunch()
}

struct AppInstaller: AppInstalling {
    let app: URL
    /// What the new version's signature must satisfy: the same app from the same developer
    private let requirement: SecRequirement?

    init(app: URL = Bundle.main.bundleURL) {
        self.app = app
        requirement = Self.developerRequirement(of: app)
    }
    init(app: URL, requirement text: String) {
        self.app = app
        var result: SecRequirement?
        SecRequirementCreateWithString(text as CFString, [], &result)
        requirement = result
    }

    var canInstall: Bool {
        let fm = FileManager.default
        return requirement != nil && fm.isWritableFile(atPath: app.path) && fm.isWritableFile(atPath: app.deletingLastPathComponent().path)
    }

    /// The old version stays untouched unless every check passes
    func install(_ diskImage: Data, version: String) async throws {
        guard let requirement else { throw GitHubReleases.failure }
        let app = app
        try await inBackground { Result { try Self.replace(app, with: diskImage, version: version, requirement: requirement) } }.get()
    }

    /// Opens the app again as soon as this process has ended
    func relaunch() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "while kill -0 \"$0\" 2>/dev/null; do sleep 0.2; done; exec /usr/bin/open \"$1\"", String(ProcessInfo.processInfo.processIdentifier), app.path]
        guard (try? process.run()) != nil else { return }
        NSApp.terminate(nil)
    }

    private nonisolated static func replace(_ app: URL, with diskImage: Data, version: String, requirement: SecRequirement) throws {
        let fm = FileManager.default
        let folder = Leftovers.newDownloadFolder(), image = folder.appendingPathComponent("app.dmg"), disk = folder.appendingPathComponent("disk")
        try fm.createDirectory(at: disk, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        try diskImage.write(to: image)
        try hdiutil("attach", "-quiet", "-nobrowse", "-noautoopen", "-readonly", "-mountpoint", disk.path, image.path)
        defer { try? hdiutil("detach", "-quiet", "-force", disk.path) }

        // On the same disk as the app, so that the final step is a quick swap
        let staging = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? fm.removeItem(at: staging) }
        let new = staging.appendingPathComponent(app.lastPathComponent)
        try fm.copyItem(at: disk.appendingPathComponent("OtoDrop.app"), to: new)
        guard isValid(new, requirement), self.version(of: new) == version else { throw GitHubReleases.failure }
        _ = try fm.replaceItemAt(app, withItemAt: new, options: .usingNewMetadataOnly)
    }

    private nonisolated static func hdiutil(_ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw GitHubReleases.failure }
    }

    private nonisolated static func version(of app: URL) -> String? {
        NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
    }

    private nonisolated static func isValid(_ app: URL, _ requirement: SecRequirement) -> Bool {
        guard let code = code(at: app) else { return false }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate)
        return SecStaticCodeCheckValidity(code, flags, requirement) == errSecSuccess
    }

    private nonisolated static func code(at app: URL) -> SecStaticCode? {
        var code: SecStaticCode?
        return SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess ? code : nil
    }

    /// Nil for a build without a developer's signature, which nothing newer could match
    private static func developerRequirement(of app: URL) -> SecRequirement? {
        var information: CFDictionary?, requirement: SecRequirement?
        guard let code = code(at: app),
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &information) == errSecSuccess,
              (information as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] != nil,
              SecCodeCopyDesignatedRequirement(code, [], &requirement) == errSecSuccess else { return nil }
        return requirement
    }
}
