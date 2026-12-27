import CryptoKit
import Foundation

/// Keeps yt-dlp current, because YouTube changes often, and tells people about new versions of OtoDrop
@MainActor
final class Updater: ObservableObject {
    enum State: Equatable { case idle, working, upToDate, failed(String) }
    @Published var state: State = .idle
    /// Set when a newer OtoDrop can be downloaded
    @Published var newAppVersion: String?

    private let tools: Tools
    private let releases: ReleaseSource
    private let appReleases: ReleaseSource
    let appVersion: String
    static let website = URL(string: "https://otodrop.mcc311.me/#install")!
    private let defaults: UserDefaults

    init(tools: Tools, releases: ReleaseSource, appReleases: ReleaseSource, appVersion: String, defaults: UserDefaults = .standard) {
        self.tools = tools
        self.releases = releases
        self.appReleases = appReleases
        self.appVersion = appVersion
        self.defaults = defaults
    }

    var ytDlpVersion: String { tools.ytDlp?.version ?? "" }

    func update() async {
        guard state != .working else { return }
        state = .working
        do {
            // First, so that a problem with yt-dlp can't hide the OtoDrop version that fixes it
            let latest = String(try await appReleases.latestVersion().trimmingPrefix("v"))
            newAppVersion = Tools.isNewer(latest, than: appVersion) ? latest : nil
            try await installLatestYtDlp()
            state = .upToDate
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Checks at launch and then once a day. Nobody asked for this check, so it doesn't report problems, but tries again next time.
    func updateQuietly(atLaunch: Bool = false, now: Date = .now) async {
        let key = "lastToolCheck"
        guard state != .working, atLaunch || now.timeIntervalSince1970 - defaults.double(forKey: key) > 86400 else { return }
        await update()
        if state == .upToDate { defaults.set(now.timeIntervalSince1970, forKey: key) }
        state = .idle
    }

    /// Adds the new version next to the old one, so a download in progress isn't disturbed
    private func installLatestYtDlp() async throws {
        let latest = try await releases.latestVersion()
        guard Tools.isNewer(latest, than: ytDlpVersion) else { return }
        let program = try await releases.file("yt-dlp", version: latest)
        let checksums = String(decoding: try await releases.file("SHA2-256SUMS", version: latest), as: UTF8.self)
        guard Self.checksum(of: "yt-dlp", in: checksums) == Self.sha256(program) else { throw GitHubReleases.failure }

        let folder = Leftovers.newUpdateFolder(in: tools.updates), fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let file = folder.appendingPathComponent(Tools.fileName(ofYtDlp: latest))
        try program.write(to: file)
        guard try await runs(file, version: latest) else { throw GitHubReleases.failure }
        try fm.moveItem(at: file, to: tools.updates.appendingPathComponent(file.lastPathComponent))
    }

    private func runs(_ file: URL, version: String) async throws -> Bool {
        let process = tools.process(ytDlp: file, ["--version"]), output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        return await inBackground {
            let text = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            process.waitUntilExit()
            return process.terminationStatus == 0 && text.trimmingCharacters(in: .whitespacesAndNewlines) == version
        }
    }

    /// Finds a file's SHA-256 in a list of "<hash>  <file>" lines
    nonisolated static func checksum(of file: String, in list: String) -> String? {
        for line in list.split(separator: "\n") {
            let parts = line.split(separator: " ").map(String.init)
            if parts.count == 2, parts[1] == file || parts[1] == "*" + file { return parts[0].lowercased() }
        }
        return nil
    }
    nonisolated static func sha256(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }
}
