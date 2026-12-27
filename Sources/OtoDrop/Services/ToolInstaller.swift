import CryptoKit
import Foundation

/// A tool OtoDrop can download and update by itself
struct ManagedTool {
    let name, repository, asset, checksums: String
    let binary: String       // the program's name inside the download
    let test: [String]       // a quick command that loads most of the program

    static let ytDlp = ManagedTool(name: "yt-dlp", repository: "yt-dlp/yt-dlp", asset: "yt-dlp_macos.zip", checksums: "SHA2-256SUMS",
                                   binary: "yt-dlp_macos", test: ["--ignore-config", "--list-impersonate-targets"])
    static let deno: ManagedTool = {
        #if arch(arm64)
        let asset = "deno-aarch64-apple-darwin.zip"
        #else
        let asset = "deno-x86_64-apple-darwin.zip"
        #endif
        return ManagedTool(name: "deno", repository: "denoland/deno", asset: asset, checksums: asset + ".sha256sum", binary: "deno", test: ["eval", "1"])
    }()

    /// Finds this tool's SHA-256 in a list of "<hash>  <file>" lines
    func checksum(in list: String) -> String? {
        for line in list.split(separator: "\n") {
            let parts = line.split(separator: " ").map(String.init)
            guard parts.count == 2, parts[0].count == 64 else { continue }
            if parts[1] == asset || parts[1] == "*" + asset { return parts[0].lowercased() }
        }
        return nil
    }
}

/// Downloads a tool, checks it against the published SHA-256 and puts it in place
@MainActor
struct ToolInstaller {
    let locator: ToolLocator
    let releases: ReleaseSource
    let isBusy: () -> Bool

    func version(of tool: ManagedTool) -> String? {
        (try? String(contentsOf: folder(of: tool).appendingPathComponent("version"), encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Does nothing if the latest version is already installed
    func install(_ tool: ManagedTool, progress: @escaping (Double) -> Void) async throws {
        let version = try await releases.latestVersion(of: tool.repository)
        if version == self.version(of: tool) { return }
        let list = try await releases.text(tool.checksums, version: version, of: tool.repository)
        guard let checksum = tool.checksum(in: list) else { throw GitHubReleases.failure }

        let staging = Leftovers.newSetupFolder(in: locator.support)
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: staging) }
        let archive = staging.appendingPathComponent("download.zip")
        try await releases.download(tool.asset, version: version, of: tool.repository, to: archive) { part in
            Task { @MainActor in progress(part) }
        }
        let files = try await prepare(tool, archive, checksum: checksum, in: staging)
        try version.write(to: files.appendingPathComponent("version"), atomically: true, encoding: .utf8)
        try await replace(tool, with: files)
    }

    private func folder(of tool: ManagedTool) -> URL { locator.support.appendingPathComponent(tool.name) }

    /// Checks and unpacks the download, and makes sure the program runs.
    /// macOS also inspects new programs on first launch, which is better done here than during the first download.
    private func prepare(_ tool: ManagedTool, _ archive: URL, checksum: String, in staging: URL) async throws -> URL {
        let files = staging.appendingPathComponent("files"), program = files.appendingPathComponent(tool.name)
        let environment = locator.environment
        let works = try await inBackground { () throws -> Bool in
            guard try sha256(archive) == checksum,
                  try succeeds("/usr/bin/ditto", ["-x", "-k", archive.path, files.path], environment) else { return false }
            if tool.binary != tool.name { try FileManager.default.moveItem(at: files.appendingPathComponent(tool.binary), to: program) }
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: program.path)
            return try succeeds(program.path, tool.test, environment)
        }
        guard works else { throw GitHubReleases.failure }
        return files
    }

    private func replace(_ tool: ManagedTool, with files: URL) async throws {
        while isBusy() { try await Task.sleep(for: .seconds(1)) }   // don't swap files that are in use
        let target = folder(of: tool)
        if FileManager.default.fileExists(atPath: target.path) { _ = try FileManager.default.replaceItemAt(target, withItemAt: files) }
        else { try FileManager.default.moveItem(at: files, to: target) }
    }
}

func sha256(_ file: URL) throws -> String {
    let handle = try FileHandle(forReadingFrom: file)
    defer { try? handle.close() }
    var hash = SHA256()
    while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty { hash.update(data: chunk) }
    return hash.finalize().map { String(format: "%02x", $0) }.joined()
}

private func succeeds(_ program: String, _ arguments: [String], _ environment: [String: String]) throws -> Bool {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: program)
    process.arguments = arguments
    process.environment = environment
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    return process.terminationStatus == 0
}
