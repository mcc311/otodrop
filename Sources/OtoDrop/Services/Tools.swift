import Foundation

/// The programs OtoDrop runs. All of them ship inside the app; only yt-dlp is replaced by newer versions.
struct Tools {
    let bundled: URL
    /// Where newer versions of yt-dlp are kept
    let updates: URL

    static let standard = Tools(
        bundled: Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/tools"),
        updates: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("OtoDrop"))

    private static let prefix = "yt-dlp-"
    static func fileName(ofYtDlp version: String) -> String { prefix + version }
    static func isNewer(_ version: String, than other: String) -> Bool { version.compare(other, options: .numeric) == .orderedDescending }

    /// The newest yt-dlp, whether it came with the app or was downloaded later
    var ytDlp: (file: URL, version: String)? {
        [bundled, updates]
            .flatMap { folder in
                ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
                    .filter { $0.hasPrefix(Self.prefix) }
                    .map { (folder.appendingPathComponent($0), String($0.dropFirst(Self.prefix.count))) }
            }
            .max { Self.isNewer($1.1, than: $0.1) }
    }

    /// A process that runs the given yt-dlp file. Python ignores the user's own settings and never writes into the app.
    func process(ytDlp file: URL, _ arguments: [String]) -> Process {
        let process = Process()
        process.executableURL = bundled.appendingPathComponent("python/bin/python3")
        process.arguments = ["-I", "-B", "-u", file.path, "--ignore-config",
                             "--ffmpeg-location", bundled.path,
                             "--no-js-runtimes", "--js-runtimes", "quickjs:" + bundled.appendingPathComponent("javascript").path] + arguments
        process.environment = ProcessInfo.processInfo.environment.merging(
            ["PATH": "/usr/bin:/bin", "SSL_CERT_FILE": "/etc/ssl/cert.pem"]) { $1 }
        process.standardInput = FileHandle.nullDevice
        return process
    }
}
