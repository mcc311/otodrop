import Foundation

/// Finds the command-line tools OtoDrop relies on
struct ToolLocator {
    static let required = ["yt-dlp", "ffmpeg", "deno"]
    /// Where OtoDrop keeps its own yt-dlp and Deno
    let support: URL
    let directories: [String]

    /// The user's own tools come first, then OtoDrop's copies, then the ffmpeg inside the app
    static let standard: ToolLocator = {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("OtoDrop")
        return ToolLocator(support: support, directories:
            [NSHomeDirectory() + "/.local/bin", "/opt/homebrew/bin", "/usr/local/bin"]
            + own(in: support) + [Bundle.main.bundlePath + "/Contents/Helpers", "/usr/bin", "/bin"])
    }()
    static func own(in support: URL) -> [String] { ["yt-dlp", "deno"].map { support.appendingPathComponent($0).path } }

    func find(_ name: String) -> String? {
        directories.map { $0 + "/" + name }.first { FileManager.default.isExecutableFile(atPath: $0) }
    }
    var missing: [String] { Self.required.filter { find($0) == nil } }
    /// True when OtoDrop uses its own copy, so it is also the one that has to update it
    func isOwn(_ name: String) -> Bool { find(name)?.hasPrefix(support.path + "/") == true }

    var environment: [String: String] {
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = directories.joined(separator: ":")
        environment["PYTHONUNBUFFERED"] = "1"
        return environment
    }
}
